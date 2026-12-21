#!/bin/bash
#Print the start position (lat,lon,alt,heading) for one vehicle.
#Usage: start_pose.sh SITE ID [SPACING]
#  SITE     a name from sites.txt, or a custom centre "lat,lon,alt,heading"
#  ID       vehicle number, from 1. ID 1 is the centre, the rest spiral outwards
#  SPACING  distance between neighbouring vehicles in metres (default 5)
#
#Vehicles sit on a hexagonal grid filled ring by ring (1, 6, 12, 18, 24...),
#so 50 vehicles at 5m spacing all fit within 20m of the centre.

SITE=$1
ID=$2
SPACING=${3:-5}
SITES_FILE="$(dirname "$0")/sites.txt"

case "$SITE" in
  *,*) CENTRE=$SITE ;;
  *)   CENTRE=$(awk -v s="$SITE" '$1 == s {print $2}' "$SITES_FILE") ;;
esac

if [ -z "$CENTRE" ]
then
  echo "Unknown SITE '$SITE'. Choose from: $(awk '!/^#/ && NF {printf "%s ", $1}' "$SITES_FILE")" >&2
  exit 1
fi

awk -v centre="$CENTRE" -v id="$ID" -v s="$SPACING" 'BEGIN {
  if (split(centre, c, ",") != 4 || id < 1 || s <= 0) {
    print "Bad start settings: need SITE lat,lon,alt,heading, ID >= 1, SPACING > 0" > "/dev/stderr"
    exit 1
  }
  rad = atan2(0, -1) / 180
  n = id - 1
  east = 0; north = 0
  if (n > 0) {
    #Find the ring, then the side of that ring, then the step along that side
    ring = 1
    while (n > 3 * ring * (ring + 1)) ring++
    m = n - 1 - 3 * ring * (ring - 1)
    side = int(m / ring); step = m % ring
    corner = side * 60 * rad; along = corner + 120 * rad
    east  = s * (ring * cos(corner) + step * cos(along))
    north = s * (ring * sin(corner) + step * sin(along))
  }
  mperdeg = 111319.5
  printf "%.7f,%.7f,%s,%s\n", c[1] + north / mperdeg, c[2] + east / (mperdeg * cos(c[1] * rad)), c[3], c[4]
}'

#end of file

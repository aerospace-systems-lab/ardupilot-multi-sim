#!/bin/bash 

echo " "
echo "STEP2(s)"
echo "Launching SITL..."

o="../ips/sitl_ip.txt"
#ip a
#Always write this container's IP to the shared file, so the gateway connects to it
#(also when SYSID is set). Use a lock so containers starting together don't clash.
SYS_IP=$(ip a | grep -E -o -m 1 "172.[0-9]{1,3}.0.[0-9]{1,3}")
echo "=+=+=+=+=+=+=+=+=+=+=+="
echo "Writing IP $SYS_IP to file..."
flock $o echo $SYS_IP >> $o
echo "=+=+=+=+=+=+=+=+=+=+=+="

if [ -z "$SYSID" ]
then
  echo "LAUNCH.SH: taking SYSID from IP address"
  SYSID=${SYS_IP##*.}
fi
#SYSID=4
echo "LAUNCH.SH: System ID will be $SYSID"

if [ -z "$STARTPOSE" ]
then
  SITE=${SITE:-hough_end}
  echo "LAUNCH.SH: working out STARTPOSE for site $SITE"
  STARTPOSE=$(bash /home/pilot/app/start_pose.sh "$SITE" "$SYSID" "${SPACING:-5}") || exit 1
fi
echo "LAUNCH.SH: Start location will be $STARTPOSE"

if [ -z "$SITL_EXE" ]
then
  SITL_EXE='arducopter'
fi

if [ -z "$SITL_OPTS" ]
then
  SITL_OPTS='--model=quad --defaults=/home/pilot/app/copter.parm '
fi

/home/pilot/bin/$SITL_EXE --sysid=$SYSID --home=$STARTPOSE $SITL_OPTS


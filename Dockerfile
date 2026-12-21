#Stage 1: download and compile everything. This stage is large, but only the
#finished programs are copied out of it, so it doesn't end up in the final image.
FROM ubuntu:22.04 AS build

#Install tools needed to compile Ardupilot
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates git wget g++ make gawk \
    python3 python3-dev python3-pip python-is-python3
RUN pip3 install empy==3.3.4 future lxml pexpect

WORKDIR /home/pilot

#Get mavp2p, which routes the MAVLink streams
RUN wget https://github.com/bluenviron/mavp2p/releases/download/v1.3.4/mavp2p_v1.3.4_linux_amd64.tar.gz
RUN tar -xvzf mavp2p_v1.3.4_linux_amd64.tar.gz

#Get the Ardupilot repo (see the README for how to use a fixed version)
RUN git clone --recursive --depth 1 https://github.com/ArduPilot/ardupilot.git
WORKDIR ardupilot

#Build arducopter (rotary), arduplane (fixed-wing/quadplane)
#ardurover (wheeled, walker, surface-boat) and ardusub (submarine/ROV)
RUN ./waf configure --board sitl
RUN ./waf copter
RUN ./waf plane
RUN ./waf rover
RUN ./waf sub


#Stage 2: the image that actually runs
FROM ubuntu:22.04

#iproute2 lets each vehicle find its own IP, procps is for the health checks
RUN apt-get update && apt-get install -y --no-install-recommends iproute2 procps \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /home/pilot
COPY --from=build /home/pilot/mavp2p ./
COPY --from=build \
    /home/pilot/ardupilot/build/sitl/bin/arducopter \
    /home/pilot/ardupilot/build/sitl/bin/arduplane \
    /home/pilot/ardupilot/build/sitl/bin/ardurover \
    /home/pilot/ardupilot/build/sitl/bin/ardusub \
    bin/
COPY app app
WORKDIR app

#Fix line endings and permissions (useful if editing from Windows)
RUN sed -i 's/\r$//' *.sh *.parm sites.txt && chmod +x *.sh

#Set the default launch command
#(this is not run when compiling)
CMD ["./launch.sh"]

#end of file

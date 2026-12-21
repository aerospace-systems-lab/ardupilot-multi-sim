# ArduPilot Multi-Vehicle Simulator

Docker image/container for multi-agent Ardupilot Software-in-the-Loop simulation. This one targets multi-vehicle simulation by exploiting the new (Oct 2020) capability in [Ardupilot](https://github.com/ArduPilot/ardupilot) to set the System ID via the command line. 

Each vehicle runs the real ArduPilot autopilot code using its built-in [SITL (Software-in-the-Loop)](https://ardupilot.org/dev/docs/sitl-simulator-software-in-the-loop.html) simulator. ArduPilot's own physics models simulate the vehicle's motion and sensors, so no external simulator (such as Gazebo) or flight hardware is needed. Vehicles are simulated independently, so they do not physically interact or collide with each other.

Built on the original [ardupilot_sitl_docker](https://github.com/arthurrichards77/ardupilot_sitl_docker) by Arthur Richards (see [Acknowledgements](#acknowledgements)).

[WORK IN PROGRESS] This has now been expanded to include surface rovers, surface boats, and submarines (ROVs).

## Prerequisites/Installs Needed
0) This will need a good amount of free storage space. Some of the apps below will consume multiple gigabytes of space.
1) Download and install [Docker Desktop](https://www.docker.com/).
   - This repository has all been developed and tested in the Windows AMD64 version, but there is no reason it shouldn't be portable in other OS/chipsets (that's the point of Docker).
   - Docker in Windows relies on an underlying WSL [Windows Subsystem for Linux](https://learn.microsoft.com/en-us/windows/wsl/install), so ensure that all installs correctly too as needed.
        - Docker might prompt and help handle this install on first launch (worked on Windows 11)
   - There is no need to make Docker accounts or sign up. It works without.
2) Clone this repo using your favourite tool (e.g. [git](https://git-scm.com/)), or just click the "<> Code" button above and "Download ZIP" and extract.
   - Recommended that its downloaded to a short file path. e.g. ```C:\GitRepos\ardupilot-multi-sim\```
3) Install [Mission Planner](https://ardupilot.org/planner/docs/mission-planner-installation.html)
4) Start Docker Desktop. Check the system tray shows the Docker logo and the status is running.
5) Navigate to the repository folder and open a Windows PowerShell in this directory.
   - Hold shift and right click in an empty space in the folder - there should be a "Open PowerShell window here" option in the context menu.
   - Else, use 'cd' commands
   - The prompt should show something like ```PS C:\GitProjects\ardupilot-multi-sim>```
6) Run the commands below.
   - The first time ```build``` is run might take some time. It effectively downloads a small Linux OS, clones the Ardupilot repository, and compiles ArduCopter, ArduRover, ArduPlane etc...


## Build and run local (tested on Windows)

Rather than pull from a docker hub, this simulation has been configured to run locally. After cloning the repo. First run the following command to build the Docker image:

 ```docker build -t ardupilot-multi-sim .```
 
Then run a multi-agent simulation using:

```docker compose -f docker-compose.gateway.yml up --scale copter=5 --scale plane=5 --scale quadp=5 --scale rover=0 --scale boat=0 --scale sub=0```

This keeps running in the window and shows the logs. Press `Ctrl+C` to stop all of the vehicles.

The ```copter=5``` type arguments indicates the number of agents of various types. How many vehicles you can run depends on your computer and the update rate (see [Performance and vehicle limits](#performance-and-vehicle-limits)). If you only want a particular type, the others must be scaled to zero i.e. for no planes ```--scale plane=0```. To run everything in the background instead, add ```--detach``` to the end.

### Choosing a start site

Set `SITE` to choose where the vehicles start. This is optional: if `SITE` is not set, `hough_end` is used.

| SITE | Location | Centre |
|---|---|---|
| `hough_end` | Hough End playing fields, Manchester | 53.436225, -2.250170 |
| `llanbedr` | Snowdonia Aerospace Centre apron | 52.817075, -4.125563 |
| `oban` | Oban Airport | 56.461868, -5.402679 |

PowerShell (the setting lasts until you close the window, or clear it with `Remove-Item Env:SITE`):

```$env:SITE="oban"; docker compose -f docker-compose.gateway.yml up --scale copter=5 --scale plane=5 --scale quadp=5 --scale rover=0 --scale boat=0 --scale sub=0```

Linux/macOS:

```SITE=oban docker compose -f docker-compose.gateway.yml up --scale copter=5 --scale plane=5 --scale quadp=5 --scale rover=0 --scale boat=0 --scale sub=0```

Vehicles start on a hexagonal grid that spirals out from the centre, 5m apart. There are positions for 50 or more vehicles at every site (50 fit within 20m of the centre), although your CPU may limit how many run reliably. Two more options:
* Set `SPACING` to change the distance between vehicles in metres (5 if not set), e.g. `$env:SPACING="10"`
* Set `SITE` to your own `lat,lon,alt,heading`, e.g. `$env:SITE="51.4234,-2.6713,47,0"`

If a site name is not recognised, the vehicles stop at startup and their logs list the valid names.

To add a named site, add a line to `app/sites.txt` and rebuild the image.

### Update rate

There are two similar Docker compose scripts. 
* ```docker-compose.gateway.yml``` sets a 2Hz update rate from all agents. Best for larger swarms (more than about 20 vehicles)
* ```docker-compose.gateway_fast.yml``` sets a 10Hz update rate. Best for smaller groups (up to about 20 vehicles)

The update rate is the only difference, so the same options work with both. For example, 3 copters at the fast rate:

```docker compose -f docker-compose.gateway_fast.yml up --scale copter=3 --scale plane=0 --scale quadp=0 --scale rover=0 --scale boat=0 --scale sub=0```

There is a small delay between the compose command and the vehicles being 'ready-to-fly'. There are delays with the docker startup and also the ardupilot EFK/position estimates. Approximatly 1 minute is usually enough time before a 'takeoff' command can be sent.

All of the individual MAVLink streams are combined into a single IP based stream using mavp2p. There are streams available on the host system via the local host (0.0.0.0 in Linux, 127.0.0.1 Windows)
* tcps:0.0.0.0:14553
* tcps:0.0.0.0:14554
* tcps:0.0.0.0:14555

Every port carries all of the vehicles, so up to three programs can connect at the same time, one per port. For example, a GCS application (such as Mission Planner) and a fleet viewer can run in parallel with an experimental control script (such as pymavlink, MAVSDK, etc). 

### Performance and vehicle limits

These results are from one computer, tested on 21/12/2026: an Intel Core i7-12700 (12 cores, 20 threads) with 128GB of memory, of which Docker could use 64GB, on Windows 11 with Docker Desktop. Most laptops are less powerful, so expect your limits to be lower. Each test used a mix of copters, planes and quadplanes.

| Vehicles | Rate | Telemetry rate received | Messages per second (each port) | CPU used (threads of 20) | Gateway CPU (cores) | Result |
|---|---|---|---|---|---|---|
| 6 | 10Hz | 10Hz | 1,700 | 1 | 0.1 | Passed |
| 20 | 10Hz | 10Hz | 5,600 | 7 | 1.5 | Passed |
| 25 | 10Hz | 9.8-10Hz | 7,000 | 10 | 2.2 | Passed |
| 30 | 10Hz | 9.9-10Hz | 8,400 | 11 | 3.3 | Passed, near the limit for 10Hz |
| 30 | 2Hz | 1.9-2Hz | 1,800 | 9 | 0.7 | Passed |
| 40 | 2Hz | 1.9-2.1Hz | 2,400 | 11 | 1.1 | Passed |
| 50 | 2Hz | 1.8-2.1Hz | 3,000 | 13 | 2.3 | Passed |
| 60 | 2Hz | 1.7-2.1Hz | 3,600 | 15 | 3.5 | Passed, at the limit of this computer (CPU at 99%) |

In every test, all vehicles connected, every connected port received every vehicle, and the simulation kept up with real time. Up to about 2% of messages were missing in the largest tests, partly because of the test tool itself.

What this means for your computer:
* **CPU is the limit, not memory.** Each vehicle uses about 8MB of memory, and the gateway about 13MB. Docker Desktop itself needs about 4GB.
* **Allow roughly a quarter to a third of a CPU thread per vehicle** on a fast desktop. A laptop with 8 threads might manage around 15-20 vehicles at 2Hz, or fewer at 10Hz. Laptops also slow down when they get hot, so leave some headroom.
* **The gateway's load grows faster than the number of vehicles.** It went from 0.1 cores with 6 vehicles to 3.3 cores with 30 at 10Hz. Most of this work is passing messages between the vehicles themselves. Using 2Hz cuts it by about five times, so switch to 2Hz first if a large group struggles.
* **Connecting more programs adds little load.** With 20 vehicles at 10Hz, the gateway used 1.41 cores with nothing connected, 1.46 with two programs and 1.61 with three, and every port still received every vehicle at about 10Hz.
* Each vehicle sends about 250-300 MAVLink messages per second at 10Hz, and about 55-65 at 2Hz.
* **Signs you have gone past your limit:** vehicles reporting lower telemetry rates than expected, vehicles dropping in and out in your ground station, or the computer becoming slow. Check Task Manager.

### Examples in Mission Planner

Once the vehicles are running, wait about a minute, then in Mission Planner select TCP, click Connect, and enter `127.0.0.1` and port `14555`. Both examples below use the default start site, Hough End.

**A swarm of 18:** 6 copters, 6 planes and 6 quadplanes.

![Mission Planner showing 18 vehicles in a hexagonal pattern at Hough End](mission_planner_18_sitl.png)

```docker compose -f docker-compose.gateway.yml up --scale copter=6 --scale plane=6 --scale quadp=6 --scale rover=0 --scale boat=0 --scale sub=0```

**One of each vehicle:** a copter, plane, quadplane, rover, boat and sub. The plane and quadplane share the same aeroplane icon.

![Mission Planner showing one of each vehicle type at Hough End](mission_planner_all_sitl.png)

```docker compose -f docker-compose.gateway.yml up --scale copter=1 --scale plane=1 --scale quadp=1 --scale rover=1 --scale boat=1 --scale sub=1```

### Flying and stopping

Don't forget to first ARM the vehicle, then issue a TAKEOFF command before the automatic disarm timeout (~10 seconds). You can fly the drones around by hand, using Guided mode. Use the drop-down box at the top right to choose which drone you're talking to. 

The Docker containers (i.e. each SITL of the drone swarm) are stopped with `Ctrl+C`, or by closing them down with the command below if `--detach` was used. The command also removes the stopped containers, so it is worth running after `Ctrl+C` too:

```docker compose -f .\docker-compose.gateway.yml down```

```docker container prune```

## Troubleshooting and tips

### Ports and firewalls
The system relies on all of the arduXXX telemetry streams being combined into a single place. The ports used might be blocked by your firewall.

### Admin permissions
Depending on your administrative privileges, some of the PowerShell scripts might need to be run as 'admin'.

### CPU power
If running multiple instances, and the system is slow, you might not have enough CPU performance. Check Task Manager, use fewer vehicles, or use the 2Hz compose file. See [Performance and vehicle limits](#performance-and-vehicle-limits) for tested numbers.

### The build fails, or vehicles behave differently after a rebuild
The ArduPilot version is deliberately not fixed. Each fresh build downloads the latest development code, which occasionally breaks or changes, so two builds made on different days may behave differently. If a build works well, keep that image until you need to update. After a rebuild, also check that the [vehicle parameters](#keeping-the-vehicle-parameters-up-to-date) are still up to date.

To use a fixed version instead, pick a tag from the [ArduPilot tags page](https://github.com/ArduPilot/ardupilot/tags) and add it to the `git clone` line in the `Dockerfile`, e.g. `git clone --branch <tag> ...`, then rebuild.

### Keeping the vehicle parameters up to date
The `.parm` files in the `app` folder are copies of ArduPilot's own simulator defaults, with a few changes listed below. ArduPilot sometimes changes or renames parameters, and any names it no longer recognises are ignored, so your settings can stop working without an obvious error. Each fresh build uses the latest ArduPilot code, so check these files from time to time, especially if a vehicle flies differently after a rebuild.

They last matched ArduPilot on 21/12/2026 (commit [`bcc7aaf`](https://github.com/ArduPilot/ardupilot/tree/bcc7aaf5cfd0d6fdeaaf50c4e1eaa977751269c2/Tools/autotest)). To update them, copy the contents of the latest versions below, add back any changes of your own, then rebuild the image:

| File in `app` | ArduPilot version |
|---|---|
| `copter.parm` | [default_params/copter.parm](https://github.com/ArduPilot/ardupilot/blob/master/Tools/autotest/default_params/copter.parm) |
| `plane.parm` | [models/plane.parm](https://github.com/ArduPilot/ardupilot/blob/master/Tools/autotest/models/plane.parm) |
| `quadplane.parm` | [default_params/quadplane.parm](https://github.com/ArduPilot/ardupilot/blob/master/Tools/autotest/default_params/quadplane.parm) |
| `rover.parm` | [default_params/rover.parm](https://github.com/ArduPilot/ardupilot/blob/master/Tools/autotest/default_params/rover.parm) |
| `motorboat.parm` | [default_params/motorboat.parm](https://github.com/ArduPilot/ardupilot/blob/master/Tools/autotest/default_params/motorboat.parm) |
| `sub.parm` | [default_params/sub-6dof.parm](https://github.com/ArduPilot/ardupilot/blob/master/Tools/autotest/default_params/sub-6dof.parm) |

**Changes from the ArduPilot defaults:** these are deliberate, so add them back whenever you update the files.

| File | Setting | Default | Reason |
|---|---|---|---|
| `quadplane.parm` | `Q_GUIDED_MODE 1` | 0 | In Guided mode, the quadplane hovers when it reaches the target instead of circling it. It may still fly there as a plane if the target is far away. |
| `quadplane.parm` | `Q_RTL_MODE 1` | 0 | On RTL, the quadplane flies back as a plane, then switches to QRTL near home and lands vertically. By default it circles home and does not land. |
| `quadplane.parm` | `WP_LOITER_RAD 100` | 60 | 100m is a more realistic minimum turn radius for most aircraft. |
| `plane.parm` | `WP_LOITER_RAD 100` | 80 | As above. |
| `plane.parm` | `RTL_CLIMB_MIN 20` | 0 | On RTL, the plane climbs 20m with its wings nearly level before turning for home, so it flies further away at first. It does this even if it is already above `RTL_ALTITUDE` (100m), then descends to that height and circles home. |

If you use a fixed version of ArduPilot (see above), take the files from that same version instead of `master`.

### Access from other computers
The MAVLink ports are open to your local network and have no password, so other people on the network may be able to connect to and control the simulated vehicles. This is useful for running a GCS on another computer. To allow only your own computer, put `127.0.0.1:` in front of each port in the compose file, e.g. `"127.0.0.1:14555:14555/tcp"`.


## Updates

* All uses of MAVProxy have been removed and replaced with [mavp2p](https://github.com/bluenviron/mavp2p).
* The multi-layer MAVLink message routing has been simplified to use a single gateway router connected directly to the container SITL instances. This significantly reduced CPU load and reduced unnessesary message routing.
* The SITL is no longer staretd as a background service to prevent orphaned SITL instances.
* Automatic starting locations now at Fenswood Farm in Bristol (defunct now)
* (work in progress) The ```copter.parm``` file has been embedded in the Docker image to allow for custom vehicle setups.
* Three vehicle types can now be run in parallel - quadcopter, plane, quadplane.
* Significantly reduced the startup time. No need for a 40s dealy now.
* Rover, ROV (sub), and boat are options but work less smoothly with Mission Planner.
* Start locations moved to Snowdonia Aerospace Center
* Start sites can now be chosen at launch (Hough End, Llanbedr or Oban), with a hexagonal start pattern


## Original project docs (below this title)

This project began as a fork of [ardupilot_sitl_docker](https://github.com/arthurrichards77/ardupilot_sitl_docker) by Arthur Richards, and some of the original instructions are below. It has since been optimised specifically for multi-agent simulation, hence some of the original features might now be broken. Use ```docker-compose.gateway.yml``` or ```docker-compose.gateway_fast.yml``` to start the containers.



## Environment Variable Reference

The default command of the container runs a [launch script] which employs environment variables to enable customization.  The full list of these is below, including their default settings. Of course, everything can be customized by overriding the command via Docker.

* SYSID : the target system ID, i.e. ```--sysid``` of the drone in the range 1-255 : default is the last number of the IP address
* STARTPOSE : the ```--home``` location for the drone in format lat,lon,alt,yaw. Overrides SITE
* SITE : a start site name from ```app/sites.txt```, or a custom centre as lat,lon,alt,heading : default is ```hough_end```
* SPACING : distance between vehicles in metres : default is 5
* SITL_EXE : the executable filename from Ardupilot's ```/build/sitl/bin``` folder : default is ```arducopter```
* SITL_OPTS : options for SITL besides ```--home``` and ```-sysid```: default is ```--model=quad --defaults=/home/pilot/app/copter.parm```

NOTE: The `.parm` vehicle configuration files in the `app` folder are local copies of the default ones (see [Keeping the vehicle parameters up to date](#keeping-the-vehicle-parameters-up-to-date)). This means you can make edits to the parameters to suit your own setup and they are not lost each time you compile the docker image. For example setting cruise airspeeds or maximum roll/pich angles.

## Similar Work

(https://hub.docker.com/r/edrdo/ardupilot-sitl-docker) was the inspiration for this work. See also (https://hub.docker.com/r/radarku/ardupilot-sitl) and many more found by searching on Docker hub.

## Acknowledgements

This simulator exists thanks to [Arthur Richards](https://github.com/arthurrichards77), who created the original [ardupilot_sitl_docker](https://github.com/arthurrichards77/ardupilot_sitl_docker) at the University of Bristol. The core idea of running each vehicle in its own container and scaling up with Docker Compose is Arthur's, and the original commits are kept in this repository's history. Thank you, Arthur!

It also relies on [ArduPilot](https://github.com/ArduPilot/ardupilot) and [mavp2p](https://github.com/bluenviron/mavp2p).

## License

Released under the [GNU General Public License v3.0](LICENSE).

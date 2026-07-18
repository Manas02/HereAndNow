# Here and Now

**Here and Now** is a minimalist mindfulness and breathwork application for Garmin smartwatches. The application provides straightforward interface for guided breathing patterns and periodic haptic reminders, directly from on your wrist.

<div align="center">
  <img src="banner.png" alt="Logo">
</div>

## Installation

**Manual Compilation and Sideloading**

Developers and users wishing to build from source can sideload the application directly. You must first install the Garmin Connect IQ SDK and configure Visual Studio Code with the official Garmin Monkey C extension. Clone this repository to your local machine and open the project workspace.

Configure your developer key and build the project targeting your specific Garmin watch model to generate the executable file. Connect your watch to your computer via USB so it mounts as a mass storage device. Locate the compiled executable file in your project directory and copy it directly into the `GARMIN/APPS` folder on your watch. Disconnect the device safely, and the application will appear in your standard activities and apps list.

## Core Functionality

The application operates as an independent activity on your device. The background service wakes briefly on a schedule to deliver a gentle haptic tap on the wrist. Opening the application immediately after a background reminder initiates a guided breathwork session.

![](hero.png)

You can configure the interval duration for these reminders and select specific breathing patterns. Manual sessions can also be initiated at any time by pressing the start button on the home screen. If logging is enabled, completed breathing sessions are saved directly to Garmin Connect as a "Being Present" meditation activity.

## Known Issues

Scheduling background tasks is a known pain in garmin. I'm trying to figure it out. I will update the code once I know better.
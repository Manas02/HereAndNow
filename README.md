# Here and Now

Here and Now is a minimalist mindfulness and breathwork application for Garmin smartwatches. The application provides straightforward tools for mental realignment, including guided breathing patterns and periodic haptic reminders, directly from your garmin.

![](banner.png)

---

## Installation

**Method 1: Connect IQ Store**

The most straightforward way to use the application is to install it from the official Garmin Connect IQ Store. Open the Connect IQ app on your mobile device, search for "Here and Now", and tap install. Your Garmin watch will automatically install the application during its next synchronization cycle.

**Method 2: Manual Compilation and Sideloading**

Developers and users wishing to build from source can sideload the application directly. You must first install the Garmin Connect IQ SDK and configure Visual Studio Code with the official Garmin Monkey C extension. Clone this repository to your local machine and open the project workspace.

Configure your developer key and build the project targeting your specific Garmin watch model to generate the executable file. Connect your watch to your computer via USB so it mounts as a mass storage device. Locate the compiled executable file in your project directory and copy it directly into the `GARMIN/APPS` folder on your watch. Disconnect the device safely, and the application will appear in your standard activities and apps list.

---

## Core Functionality

The application operates as an independent activity on your device. The background service wakes briefly on a schedule to deliver a gentle haptic tap on the wrist. Opening the application immediately after a background reminder initiates a guided breathwork session.

![](hero.png)

You can configure the interval duration for these reminders and select specific breathing patterns. Manual sessions can also be initiated at any time by pressing the start button on the home screen. If logging is enabled, completed breathing sessions are saved directly to Garmin Connect as a "Being Present" meditation activity.
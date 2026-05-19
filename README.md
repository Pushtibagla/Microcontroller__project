# Digital Clock with Alarm using ATmega32

A simple Digital Clock with Alarm system built using the ATmega32 microcontroller and Embedded C.

## Features
- Real-time clock display (HH:MM:SS)
- Alarm setting functionality
- 16x2 LCD display interface
- Push button controls
- Buzzer alarm notification
- Timer1 interrupt-based timing

## Hardware Used
- ATmega32
- 16x2 LCD
- Push Buttons
- Buzzer
- 11.0592 MHz Crystal Oscillator

## Pin Connections

### LCD
- Data Pins → PORTB
- RS → PD6
- E → PD5

### Buttons
- Mode → PA4
- Alarm ON/OFF → PA5
- Hour +/- → PA2, PA3
- Minute +/- → PA0, PA1

### Buzzer
- PD7

## Software
- Embedded C
- AVR GCC / XC8
- Microchip Studio / Proteus

## Working
Timer1 generates a 1-second interrupt to update the clock.  
The LCD continuously displays current time and alarm time.  
When the set alarm matches the clock time, the buzzer turns ON.

## Author
Embedded Systems Project using AVR ATmega32.

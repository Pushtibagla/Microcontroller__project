/*
 * ===================================================================
 * Final Digital Clock with Alarm using ATmega32 (XC8 Compiler Ready)
 * ===================================================================
 * This code is professionally structured to be efficient and avoid 
 * compiler-specific errors related to memory spaces and non-standard
 * functions. It should compile cleanly with the XC8 compiler.
 *
 * Hardware Connections:
 * - LCD Data (D0-D7) -> PORTB
 * - LCD RS -> PD6
 * - LCD E  -> PD5
 * - Buttons -> PORTA (Internal Pull-ups Enabled)
 * - Buzzer -> PD7
 * - Crystal: 11.0592 MHz
 */

#include <avr/io.h>
#include <avr/interrupt.h>
#define F_CPU 11059200UL
#include <util/delay.h>

// --- Pin Definitions for Readability ---
#define LCD_CTRL_PORT       PORTD
#define LCD_E_PIN           PD5
#define LCD_RS_PIN          PD6
#define BUZZER_PORT         PORTD
#define BUZZER_PIN          PD7
#define BUTTON_PIN          PINA
#define MODE_BUTTON         4
#define ALARM_ON_OFF_BUTTON 5
#define HOUR_PLUS_BUTTON    2
#define HOUR_MINUS_BUTTON   3
#define MIN_PLUS_BUTTON     0
#define MIN_MINUS_BUTTON    1

// --- Function Prototypes ---
void lcd_send_command(unsigned char command);
void lcd_send_char(unsigned char character);
void lcd_send_string(const char *string);
void lcd_init(void);

// --- Global Time Variables (Volatile for ISR safety) ---
static volatile uint8_t SEC = 0;
static volatile uint8_t MIN = 0;
static volatile uint8_t HOU = 0;

int main(void) {
    uint8_t ALMIN = 0;
    uint8_t ALHOU = 0;

    // --- Port Initialization ---
    DDRB = 0xFF; // PORTB (LCD Data) is all output
    DDRD = 0xFF; // PORTD (LCD Control, Buzzer) is all output
    DDRA = 0x00; // PORTA (Buttons) is all input
    PORTA = 0xFF; // Enable internal pull-up resistors for PORTA

    // --- Timer1 Initialization for 1-second interrupt ---
    TCCR1B = (1 << WGM12) | (1 << CS12) | (1 << CS10); // CTC mode, 1024 prescaler
    OCR1A = 10800; // Ticks for 1 second: (11059200 / 1024)
    TIMSK |= (1 << OCIE1A); // Enable Timer1 compare match interrupt
    sei(); // Enable global interrupts

    // --- System Initialization ---
    lcd_init();

    // --- Main Application Loop ---
    while (1) {
        // --- Display Logic ---
        lcd_send_command(0x80); // Cursor to start of line 1
        lcd_send_char('0' + (HOU / 10));
        lcd_send_char('0' + (HOU % 10));
        lcd_send_char(':');
        lcd_send_char('0' + (MIN / 10));
        lcd_send_char('0' + (MIN % 10));
        lcd_send_char(':');
        lcd_send_char('0' + (SEC / 10));
        lcd_send_char('0' + (SEC % 10));
        
        lcd_send_command(0xC0); // Cursor to start of line 2
        lcd_send_string("ALARM ");
        lcd_send_char('0' + (ALHOU / 10));
        lcd_send_char('0' + (ALHOU % 10));
        lcd_send_char(':');
        lcd_send_char('0' + (ALMIN / 10));
        lcd_send_char('0' + (ALMIN % 10));

        // --- Alarm Status and Buzzer Logic ---
        if (bit_is_set(BUTTON_PIN, ALARM_ON_OFF_BUTTON)) {
            lcd_send_string(" ON ");
            // Activate buzzer for the first second of the alarm minute
            if ((ALHOU == HOU) && (ALMIN == MIN) && (SEC == 0)) {
                BUZZER_PORT |= (1 << BUZZER_PIN); 
            }
        } else {
            lcd_send_string(" OFF");
            BUZZER_PORT &= ~(1 << BUZZER_PIN); 
        }

        // --- Button Input Logic ---
        if (bit_is_set(BUTTON_PIN, MODE_BUTTON)) { // Mode: SET TIME
            if (bit_is_clear(BUTTON_PIN, HOUR_PLUS_BUTTON)) { HOU = (HOU + 1) % 24; _delay_ms(200); }
            if (bit_is_clear(BUTTON_PIN, HOUR_MINUS_BUTTON)) { HOU = (HOU == 0) ? 23 : HOU - 1; _delay_ms(200); }
            if (bit_is_clear(BUTTON_PIN, MIN_PLUS_BUTTON)) { MIN = (MIN + 1) % 60; _delay_ms(200); }
            if (bit_is_clear(BUTTON_PIN, MIN_MINUS_BUTTON)) { MIN = (MIN == 0) ? 59 : MIN - 1; _delay_ms(200); }
        } else { // Mode: SET ALARM
            if (bit_is_clear(BUTTON_PIN, HOUR_PLUS_BUTTON)) { ALHOU = (ALHOU + 1) % 24; _delay_ms(200); }
            if (bit_is_clear(BUTTON_PIN, HOUR_MINUS_BUTTON)) { ALHOU = (ALHOU == 0) ? 23 : ALHOU - 1; _delay_ms(200); }
            if (bit_is_clear(BUTTON_PIN, MIN_PLUS_BUTTON)) { ALMIN = (ALMIN + 1) % 60; _delay_ms(200); }
            if (bit_is_clear(BUTTON_PIN, MIN_MINUS_BUTTON)) { ALMIN = (ALMIN == 0) ? 59 : ALMIN - 1; _delay_ms(200); }
        }
    }
}

// ISR: Called automatically every second by Timer1
ISR(TIMER1_COMPA_vect) {
    SEC++;
    if (SEC == 60) {
        SEC = 0;
        MIN++;
        if (MIN == 60) {
            MIN = 0;
            HOU++;
            if (HOU == 24) {
                HOU = 0;
            }
        }
    }
}

// --- LCD Driver Functions ---

void lcd_init(void) {
    _delay_ms(20);
    lcd_send_command(0x38); // 8-bit mode, 2-line display, 5x7 font
    lcd_send_command(0x0C); // Display ON, Cursor OFF
    lcd_send_command(0x01); // Clear display
    _delay_ms(2);
    lcd_send_command(0x06); // Increment cursor on write
}

void lcd_send_command(unsigned char command) {
    PORTB = command;
    LCD_CTRL_PORT &= ~(1 << LCD_RS_PIN); // RS=0 for command
    LCD_CTRL_PORT |= (1 << LCD_E_PIN);   // Pulse E high
    _delay_us(1);
    LCD_CTRL_PORT &= ~(1 << LCD_E_PIN);  // Pulse E low
    _delay_ms(2);
}

void lcd_send_char(unsigned char character) {
    PORTB = character;
    LCD_CTRL_PORT |= (1 << LCD_RS_PIN);  // RS=1 for data
    LCD_CTRL_PORT |= (1 << LCD_E_PIN);   // Pulse E high
    _delay_us(1);
    LCD_CTRL_PORT &= ~(1 << LCD_E_PIN);  // Pulse E low
    _delay_us(50);
}

void lcd_send_string(const char *string) {
    while (*string != '\0') {
        lcd_send_char(*string++);
    }
}

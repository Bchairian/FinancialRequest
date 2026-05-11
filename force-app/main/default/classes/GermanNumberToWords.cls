/**
 * @description Provides a utility method to convert a number (Decimal) into its German word representation,
 * including the fractional part (digits after the comma). The fractional part is compounded (e.g., 0.45 is "null Komma fünfundvierzig").
 */
public with sharing class GermanNumberToWords {

    // Maps for the basic number words (UNITS and TENS remain the same)
    private static final Map<Integer, String> UNITS = new Map<Integer, String>{
        0 => 'null', 1 => 'eins', 2 => 'zwei', 3 => 'drei', 4 => 'vier', 5 => 'fünf',
        6 => 'sechs', 7 => 'sieben', 8 => 'acht', 9 => 'neun', 10 => 'zehn',
        11 => 'elf', 12 => 'zwölf', 13 => 'dreizehn', 14 => 'vierzehn', 15 => 'fünfzehn',
        16 => 'sechzehn', 17 => 'siebzehn', 18 => 'achtzehn', 19 => 'neunzehn'
    };

    private static final Map<Integer, String> TENS = new Map<Integer, String>{
        2 => 'zwanzig', 3 => 'dreißig', 4 => 'vierzig', 5 => 'fünfzig',
        6 => 'sechzig', 7 => 'siebzig', 8 => 'achtzig', 9 => 'neunzig'
    };

    /**
     * @description Converts a Decimal number into its German word representation, including the fractional part.
     * The fractional part is compounded.
     * @param inputNumber The decimal number to convert.
     * @return The number written out in German words, with 'Komma' separating whole and fractional parts.
     */
    public static String numberToWord(Decimal inputNumber) {
        if (inputNumber == null) {
            return '';
        }

        // 1. Get the integer and fractional parts
        Long wholeNumber = inputNumber.longValue();
        
        String fullString = String.valueOf(inputNumber);
        String fractionalString = '';
        
        if (fullString.contains('.')) {
            fractionalString = fullString.substring(fullString.indexOf('.') + 1);
        }

        String result = '';
        
        // Determine if the overall number is negative
        boolean isNegative = inputNumber < 0;
        
        // 2. Process the whole number part
        String wholeNumberWords = convertWholeNumber(wholeNumber);
        
        // Handle "minus null" and simple "null" for numbers between -1 and 1
        if (wholeNumber == 0) {
            wholeNumberWords = isNegative ? 'minus null' : UNITS.get(0); // 'null'
        }


        // 3. Process the fractional part (now compounded)
        String fractionalWords = '';
        if (!String.isBlank(fractionalString)) {
            Long fractionalValue;
            try {
                // Parse the string into a Long to allow compounding logic to work
                fractionalValue = Long.valueOf(fractionalString);
            } catch (Exception e) {
                // Fallback for fractional part too long for Long
                return 'Fehler: Dezimalteil ist zu lang für vollständige Konvertierung.';
            }
            
            // Decimal Zero Handling: Ignore translation if fractional part is zero.
            if (fractionalValue == 0) {
                fractionalWords = ''; // Do not append "Komma null"
            } else {
                // Use the integer block conversion logic for compounding
                // We use convertIntegerBlock because it correctly uses convert999 for numbers < 1000
                fractionalWords = convertIntegerBlock(fractionalValue); 
            }
        }

        // 4. Combine the results
        if (String.isBlank(fractionalWords)) {
            result = wholeNumberWords;
        } else {
            // Combine whole part, "Komma", and compounded fractional part
            result = wholeNumberWords + ' komma ' + fractionalWords;
        }
        
        // Final cleanup
        return result.replaceAll('  ', ' ').trim();
    }
    
    /**
     * @description Converts an integer block (Long) into German words, including magnitude words (tausend, million).
     * This is the core logic, modified to NOT handle the sign, as the sign is handled in numberToWord().
     * @param inputNumber The whole number (Long) to convert.
     * @return The number written out in German words, including magnitudes.
     */
    private static String convertIntegerBlock(Long inputNumber) {
        if (inputNumber == null) return '';
        if (inputNumber == 0) return UNITS.get(0);

        String result = '';
        Long absNumber = Math.abs(inputNumber);

        // Process the number in blocks of 1000, starting from the largest (billions)
        Long magnitude = 1000000000L;
        String[] magnitudeWords = new String[]{'Milliarde', 'Million', 'tausend', ''};
        String[] magnitudePlurals = new String[]{'Milliarden', 'Millionen', 'tausend', ''};

        Long remaining = absNumber;
        Integer index = 0;

        // FIX: Change loop condition to stop when magnitude is less than 1000, 
        // ensuring the last 0-999 block is handled after the loop.
        while (magnitude >= 1000 && remaining > 0) {
            Long blockValue = remaining / magnitude;
            remaining = Math.mod(remaining, magnitude); 

            if (blockValue > 0) {
                String magnitudeWord = magnitudeWords[index];
                String magnitudePlural = magnitudePlurals[index];
                String blockWords = convert999(blockValue);

                // Handling Milliarden (Billions) and Millionen (Millions)
                if (magnitude >= 1000000) {
                    if (blockValue == 1) {
                        blockWords = (magnitude == 1000000000L) ? 'eine' : 'eine';
                        magnitudeWord = magnitudeWords[index];
                    } else {
                        magnitudeWord = magnitudePlural;
                    }
                    
                    result += blockWords + ' ' + magnitudeWord;
                    result += (remaining > 0 || index < 3) ? ' ' : ''; 
                } 
                // Handling Tausend (Thousands) is unique: must be compounded and not pluralized
                else if (magnitude == 1000) {
                    if (blockValue == 1) {
                         result += 'eintausend';
                    } else {
                        // Correctly compounds the thousands block (e.g., 'zehntausend')
                        result += convert999(blockValue) + 'tausend';
                    }
                    result += (remaining > 0 || index < 3) ? ' ' : ''; 
                }
            }

            // Move to the next magnitude 
            magnitude = (magnitude == 1000000000L) ? 1000000L : (magnitude == 1000000L ? 1000L : 1L);
            index++;
        }

        // 3. Process the last block (units 1-999) 
        // This 'remaining' value is now guaranteed to hold the 0-999 remainder (e.g., 400 for 1400)
        if (remaining > 0) {
            result += convert999(remaining);
        }
        
        return result.replaceAll('  ', ' ').trim();
    }


    /**
     * @description Converts the whole number part (Long) into German words, including the sign.
     * Used for the whole number part in numberToWord().
     * @param inputNumber The whole number (Long) to convert.
     * @return The whole number written out in German words.
     */
    private static String convertWholeNumber(Long inputNumber) {
        if (inputNumber == null) return '';

        String result = '';
        if (inputNumber < 0) {
            result += 'minus ';
        }
        
        result += convertIntegerBlock(Math.abs(inputNumber));
        return result.trim();
    }


    /**
     * @description Converts a number block (1 to 999) into German words. This is the compounding logic.
     * @param n The number block (1 to 999).
     * @return The number written out in German words.
     */
    private static String convert999(Long n) {
        String words = '';
        Integer num = n.intValue();

        if (num >= 100) {
            // Hundreds: 'einhundert', 'zweihundert', etc.
            Integer hundreds = num / 100;
            words += (hundreds == 1 ? 'ein' : UNITS.get(hundreds)) + 'hundert';
            num = Math.mod(num, 100); 

            if (num > 0) {
                words += ''; 
            }
        }

        if (num > 0) {
            if (num < 20) {
                // Units 1-19
                String unitWord = UNITS.get(num);
                // Special handling for 'eins' if compounded (e.g., 'einhundert(ein)s')
                if (unitWord == 'eins' && words != '') { 
                    unitWord = 'eins'; 
                }
                words += unitWord;

            } else {
                // Tens 20-99
                Integer unit = Math.mod(num, 10); 
                Integer ten = num / 10;
                
                String unitWord = '';
                if (unit > 0) {
                    unitWord = (unit == 1) ? 'ein' : UNITS.get(unit); 
                    unitWord += 'und';
                }
                
                words += unitWord + TENS.get(ten);
            }
        }

        return words;
    }
}
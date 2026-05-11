/**
 * @description Test class for GermanNumberToWords.cls.
 * It verifies the correct German word translation for various numeric inputs,
 * including integers, large numbers, negative values, and decimal numbers.
 */
@IsTest
private class GermanNumberToWordsTest {

    /**
     * @description Test method for single and double digit numbers (0-99).
     */
    @IsTest
    static void testSmallIntegers() {
        // Zero
        System.assertEquals('null', GermanNumberToWords.numberToWord(0), 'Test Failed: Zero');

        // Single Digits
        System.assertEquals('eins', GermanNumberToWords.numberToWord(1), 'Test Failed: One');
        System.assertEquals('neun', GermanNumberToWords.numberToWord(9), 'Test Failed: Nine');

        // Teens (10-19)
        System.assertEquals('zehn', GermanNumberToWords.numberToWord(10), 'Test Failed: Ten');
        System.assertEquals('zwölf', GermanNumberToWords.numberToWord(12), 'Test Failed: Twelve');
        System.assertEquals('neunzehn', GermanNumberToWords.numberToWord(19), 'Test Failed: Nineteen');

        // Tens (20, 30, ...)
        System.assertEquals('zwanzig', GermanNumberToWords.numberToWord(20), 'Test Failed: Twenty');
        System.assertEquals('dreißig', GermanNumberToWords.numberToWord(30), 'Test Failed: Thirty');
        System.assertEquals('achtzig', GermanNumberToWords.numberToWord(80), 'Test Failed: Eighty');

        // Compound Numbers (21-99)
        System.assertEquals('einundzwanzig', GermanNumberToWords.numberToWord(21), 'Test Failed: Twenty-one');
        System.assertEquals('sechsundsiebzig', GermanNumberToWords.numberToWord(76), 'Test Failed: Seventy-six');
        System.assertEquals('neunundneunzig', GermanNumberToWords.numberToWord(99), 'Test Failed: Ninety-nine');
    }

    /**
     * @description Test method for numbers in the hundreds and thousands.
     */
    @IsTest
    static void testHundredsAndThousands() {
        // Hundreds
        System.assertEquals('einhundert', GermanNumberToWords.numberToWord(100), 'Test Failed: 100');
        System.assertEquals('zweihundert', GermanNumberToWords.numberToWord(200), 'Test Failed: 200');
        System.assertEquals('neunhundertneunundneunzig', GermanNumberToWords.numberToWord(999), 'Test Failed: 999');

        // Hundreds with remainder (101-199)
        System.assertEquals('einhunderteins', GermanNumberToWords.numberToWord(101), 'Test Failed: 101');
        System.assertEquals('einhundertfünfzig', GermanNumberToWords.numberToWord(150), 'Test Failed: 150');
        System.assertEquals('zweihundertdreiundvierzig', GermanNumberToWords.numberToWord(243), 'Test Failed: 243');
    }

    @IsTest
    static void testDecimalNumbers() {
        

        // Fractional part as a number block
        System.assertEquals('zwei komma vierhundertfünfundzwanzig', GermanNumberToWords.numberToWord(2.425), 'Test Failed: Fractional Block');
        System.assertEquals('null komma neunhundertneunundneunzig', GermanNumberToWords.numberToWord(0.999), 'Test Failed: Zero Point');


        // Negative decimal
        System.assertEquals('minus drei komma fünf', GermanNumberToWords.numberToWord(-3.5), 'Test Failed: Negative Decimal');
    }

}
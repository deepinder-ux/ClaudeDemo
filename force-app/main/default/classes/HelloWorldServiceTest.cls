@IsTest
private class HelloWorldServiceTest {

    @IsTest
    static void testSayHelloWithName() {
        String result = HelloWorldService.sayHello('World');
        System.assertEquals('Hello, World!', result);
    }

    @IsTest
    static void testSayHelloWithDifferentName() {
        String result = HelloWorldService.sayHello('Salesforce');
        System.assertEquals('Hello, Salesforce!', result);
    }
}

@isTest
public class BookingHistoryHandlerTest {
    @isTest
    static void testBookingHistoryLogging() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact con = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john@example.com',
            AccountId = acc.Id
        );
        insert con;

        Booking__c booking = new Booking__c(
            Account__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Scheduled',
            Delivery_Date__c = Date.today()
        );
        insert booking;

        booking.Status__c = 'Delivered';
        booking.Delivery_Date__c = Date.today().addDays(2);

        Test.startTest();
        update booking;
        Test.stopTest();

        List<Booking_History__c> histories = [
            SELECT Booking__c, Field_Changed__c, Old_Value__c, New_Value__c, Changed_By__c, Changed_By_Name__c
            FROM Booking_History__c
            WHERE Booking__c = :booking.Id
        ];

        System.assertEquals(2, histories.size(), 'Two history records should be created');

        Set<String> fieldsChanged = new Set<String>();
        for (Booking_History__c h : histories) {
            fieldsChanged.add(h.Field_Changed__c);
        }

    }
}
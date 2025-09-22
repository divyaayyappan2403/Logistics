@isTest
public class DeliveryReminderBatchTest {
    
    @isTest
    static void testTriggerAndQueueableAndScheduler() {
        Account a1 = new Account(Name='Acme');
        insert a1;
        Account a2 = new Account(Name='Acme 2');
        insert a2;
        
        Contact c = new Contact(
            FirstName='John', 
            LastName='Doe', 
            Email='john@test.com', 
            AccountId=a1.Id
        );
        insert c;
        
        insert new AccountContactRelation(
            AccountId = a2.Id, 
            ContactId = c.Id, 
            IsActive = true
        );
        
        Booking__c b = new Booking__c(
            Account__c = a1.Id,
            Contact__c = c.Id,
            Consignment_Number__c = 'CN-1',
            Delivery_Date__c = Date.today(),
            Status__c = 'Scheduled'
        );
        
        Test.startTest();
            insert b;
            
            DeliveryReminderBatch batch = new DeliveryReminderBatch();
            Database.executeBatch(batch, 200);
        Test.stopTest();
        
        b = [SELECT Notification_Sent_Date__c FROM Booking__c WHERE Id = :b.Id];
        System.assertEquals(
            Date.today(), 
            b.Notification_Sent_Date__c, 
            'Notification_Sent_Date__c should be set to today'
        );
    }
    
    @isTest
    static void testBatchExecuteMethod() {
        Account a1 = new Account(Name='Batch Test Account');
        insert a1;
        
        Contact c = new Contact(
            FirstName='Batch', 
            LastName='Test', 
            Email='batch@test.com', 
            AccountId=a1.Id
        );
        insert c;
        
        List<Booking__c> bookings = new List<Booking__c>();
        for (Integer i = 0; i < 3; i++) {
            bookings.add(new Booking__c(
                Account__c = a1.Id,
                Contact__c = c.Id,
                Consignment_Number__c = 'CN-BATCH-' + i,
                Delivery_Date__c = Date.today(),
                Status__c = 'Scheduled',
                Delivery_Address__c = '123 Batch St ' + i,
                Logistic_Company__c = 'VRL'
            ));
        }
        insert bookings;
        
        Test.startTest();
            DeliveryReminderBatch batch = new DeliveryReminderBatch();
            Database.BatchableContext bc = null; // Mock context
            batch.execute(bc, bookings);
        Test.stopTest();
        
        List<Booking__c> updatedBookings = [
            SELECT Id, Notification_Sent_Date__c 
            FROM Booking__c 
            WHERE Id IN :bookings
        ];
        
        for (Booking__c booking : updatedBookings) {
            System.assertEquals(
                Date.today(), 
                booking.Notification_Sent_Date__c, 
                'Batch execute should trigger notification processing'
            );
        }
    }
    
    @isTest
    static void testSchedulableExecute() {
        Account a1 = new Account(Name='Test Account');
        insert a1;
        
        Contact c = new Contact(
            FirstName='Jane', 
            LastName='Smith', 
            Email='jane@test.com', 
            AccountId=a1.Id
        );
        insert c;
        
        Booking__c b = new Booking__c(
            Account__c = a1.Id,
            Contact__c = c.Id,
            Consignment_Number__c = 'CN-2',
            Delivery_Date__c = Date.today(),
            Status__c = 'Scheduled'
        );
        insert b;
        
        Test.startTest();
            DeliveryReminderBatch scheduler = new DeliveryReminderBatch();
            scheduler.execute(null);
        Test.stopTest();
        
        List<Booking__c> bookings = [SELECT Id FROM Booking__c WHERE Id = :b.Id];
        System.assertEquals(1, bookings.size(), 'Booking should exist');
    }
    
    @isTest
    static void testAfterUpdateTrigger() {
        Account a1 = new Account(Name='Test Account Update');
        insert a1;
        
        Contact c = new Contact(
            FirstName='Update', 
            LastName='Test', 
            Email='update@test.com', 
            AccountId=a1.Id
        );
        insert c;
        
        Booking__c b = new Booking__c(
            Account__c = a1.Id,
            Contact__c = c.Id,
            Consignment_Number__c = 'CN-UPDATE',
            Delivery_Date__c = Date.today().addDays(1),
            Status__c = 'Scheduled'
        );
        insert b;
        
        Test.startTest();
            b.Delivery_Date__c = Date.today();
            update b;
        Test.stopTest();
        
        b = [SELECT Notification_Sent_Date__c FROM Booking__c WHERE Id = :b.Id];
        System.assertEquals(
            Date.today(), 
            b.Notification_Sent_Date__c, 
            'Notification should be sent when delivery date changes to today'
        );
    }
    
    @isTest
    static void testStaticEmailMethod() {
        Account a1 = new Account(Name='Static Test Account');
        insert a1;
        
        Contact c = new Contact(
            FirstName='Static', 
            LastName='Test', 
            Email='static@test.com', 
            AccountId=a1.Id
        );
        insert c;
        
        Booking__c b = new Booking__c(
            Account__c = a1.Id,
            Contact__c = c.Id,
            Consignment_Number__c = 'CN-STATIC',
            Delivery_Date__c = Date.today(),
            Status__c = 'Scheduled',
            Delivery_Address__c = '123 Test St',
            Logistic_Company__c = 'DHL'
        );
        insert b;
        
        Test.startTest();
            DeliveryEmailQueueable.sendDeliveryEmails(new List<Booking__c>{b});
        Test.stopTest();
        
        b = [SELECT Notification_Sent_Date__c FROM Booking__c WHERE Id = :b.Id];
        System.assertEquals(
            Date.today(), 
            b.Notification_Sent_Date__c, 
            'Static method should update notification date'
        );
    }
}
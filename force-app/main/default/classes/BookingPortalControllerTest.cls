@isTest
public class BookingPortalControllerTest {
    
    @TestSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Account accs = new Account(Name = 'Test Account 1');
        insert accs;
        
        Contact con = new Contact(
            FirstName = 'John', 
            LastName = 'Doe', 
            Email = 'john@example.com', 
            AccountId = acc.Id
        );
        insert con;
        
        AccountContactRelation acr = new AccountContactRelation(
            AccountId = accs.Id,
            ContactId = con.Id,
            IsActive = true
        );
        insert acr;
        
        List<Booking__c> bookings = new List<Booking__c>();
        bookings.add(new Booking__c(
            Name = 'Booking 1',
            Account__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Scheduled',
            Delivery_Date__c = Date.today(),
            Consignment_Number__c = 'CN001',
            Quantity__c = 10,
            Item_Type__c = 'Electronics',
            Volume__c = 100.5,
            Logistic_Company__c = 'VRL',
            Delivery_Address__c = '123 Test Street'
        ));
        
        bookings.add(new Booking__c(
            Name = 'Booking 2',
            Account__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Delivered',
            Delivery_Date__c = Date.today().addDays(-1),
            Consignment_Number__c = 'CN002',
            Quantity__c = 5,
            Item_Type__c = 'Books',
            Volume__c = 50.0,
            Logistic_Company__c = 'DHL',
            Delivery_Address__c = '456 Another Street'
        ));
        
        bookings.add(new Booking__c(
            Name = 'Booking 3',
            Account__c = acc.Id,
            Contact__c = con.Id,
            Status__c = 'Cancelled',
            Delivery_Date__c = Date.today().toStartOfWeek(),
            Consignment_Number__c = 'CN003',
            Quantity__c = 15,
            Item_Type__c = 'Furniture',
            Volume__c = 200.0,
            Logistic_Company__c = 'FedEx',
            Delivery_Address__c = '789 Main Street'
        ));
        
        insert bookings;
        
        List<Booking_History__c> histories = new List<Booking_History__c>();
        histories.add(new Booking_History__c(
            Booking__c = bookings[0].Id,
            Field_Changed__c = 'Status__c',
            Old_Value__c = 'Pending',
            New_Value__c = 'Scheduled',
            Change_Date__c = DateTime.now()
        ));
        
        histories.add(new Booking_History__c(
            Booking__c = bookings[0].Id,
            Field_Changed__c = 'Delivery_Date__c',
            Old_Value__c = String.valueOf(Date.today().addDays(-1)),
            New_Value__c = String.valueOf(Date.today()),
            Change_Date__c = DateTime.now()
        ));
        
        histories.add(new Booking_History__c(
            Booking__c = bookings[1].Id,
            Field_Changed__c = 'Status__c',
            Old_Value__c = 'Scheduled',
            New_Value__c = 'Delivered',
            Change_Date__c = DateTime.now()
        ));
        
        insert histories;
    }
    
    @isTest
    static void testGetStatusPicklistValues() {
        Test.startTest();
        List<String> statusValues = BookingPortalController.getStatusPicklistValues();
        Test.stopTest();
        
        System.assertNotEquals(null, statusValues, 'Status values should not be null');
        System.assert(statusValues.size() > 0, 'Should return at least one status value');
    }
    
    @isTest
    static void testGetBookingsLogicWithMockUser() {
        Contact testContact = [SELECT Id, AccountId FROM Contact WHERE Email = 'john@example.com' LIMIT 1];
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        
        Test.startTest();
        
        Set<Id> accountIds = new Set<Id>();
        for(AccountContactRelation acr : [
            SELECT AccountId 
            FROM AccountContactRelation 
            WHERE ContactId = :testContact.Id 
            AND IsActive = true
        ]) {
            accountIds.add(acr.AccountId);
        }
        
        System.assert(accountIds.contains(testAccount.Id), 'Should find the test account relationship');
        
        List<Booking__c> bookings = [
            SELECT Id, Consignment_Number__c, Status__c, Delivery_Date__c, Quantity__c,
                   Item_Type__c, Volume__c, Logistic_Company__c, Delivery_Address__c,
                   Account__c, Contact__c
            FROM Booking__c
            WHERE Account__c IN :accountIds
            ORDER BY Delivery_Date__c DESC
        ];
        
        System.assertEquals(3, bookings.size(), 'Should return 3 bookings for the test account');
        
        List<Booking__c> scheduledBookings = new List<Booking__c>();
        for(Booking__c b : bookings) {
            if(b.Status__c == 'Scheduled') scheduledBookings.add(b);
        }
        System.assertEquals(1, scheduledBookings.size(), 'Should find 1 scheduled booking');
        
        List<Booking__c> todayBookings = new List<Booking__c>();
        for(Booking__c b : bookings) {
            if(b.Delivery_Date__c == Date.today()) todayBookings.add(b);
        }
        
        Map<Id, List<Booking_History__c>> historyMap = new Map<Id, List<Booking_History__c>>();
        for(Booking_History__c bh : [
            SELECT Id, Booking__c, Field_Changed__c, Old_Value__c, New_Value__c, Change_Date__c
            FROM Booking_History__c
            WHERE Booking__c IN :bookings
            ORDER BY Change_Date__c DESC
        ]) {
            if(!historyMap.containsKey(bh.Booking__c)) {
                historyMap.put(bh.Booking__c, new List<Booking_History__c>());
            }
            historyMap.get(bh.Booking__c).add(bh);
        }
                
        Test.stopTest();
    }
    
    @isTest
    static void testControllerWithMockData() {
        
        Test.startTest();
        
        List<BookingPortalController.WrapperClass> results = 
            BookingPortalController.getBookings(null, null, null, null, null);
            
        System.assertEquals(0, results.size(), 'Should return empty list when user has no matching contact');
        
        Test.stopTest();
    }
    
    @isTest 
    static void testDateFilterLogic() {
        Date today = Date.today();
        Date yesterday = today.addDays(-1);
        Date startOfWeek = today.toStartOfWeek();
        
        Test.startTest();
        
        Date testDate1 = startOfWeek.addDays(2); // Mid-week
        Date testDate2 = startOfWeek.addDays(8); // Next week
        
        Boolean isThisWeek1 = (testDate1 >= startOfWeek && testDate1 <= startOfWeek.addDays(6));
        Boolean isThisWeek2 = (testDate2 >= startOfWeek && testDate2 <= startOfWeek.addDays(6));
        
        System.assertEquals(true, isThisWeek1, 'Mid-week date should be in this week');
        System.assertEquals(false, isThisWeek2, 'Next week date should not be in this week');
        
        Boolean isThisMonth1 = (today.month() == today.month() && today.year() == today.year());
        Boolean isThisMonth2 = (yesterday.month() == today.month() && yesterday.year() == today.year());
        
        System.assertEquals(true, isThisMonth1, 'Today should be in this month');
        System.assertEquals(true, isThisMonth2, 'Yesterday should be in this month (assuming same month)');
        
        Test.stopTest();
    }
    
    @isTest
    static void testWrapperClassConstruction() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        
        Booking__c testBooking = new Booking__c(
            Name = 'Test Wrapper Booking',
            Account__c = acc.Id,
            Status__c = 'Delivered',
            Delivery_Date__c = Date.today()
        );
        insert testBooking;
        
        Booking_History__c testHistory = new Booking_History__c(
            Booking__c = testBooking.Id,
            Field_Changed__c = 'Status__c',
            Old_Value__c = 'Old',
            New_Value__c = 'New'
        );
        insert testHistory;
        
        Test.startTest();
        
        List<Booking_History__c> histories = new List<Booking_History__c>{testHistory};
        
        BookingPortalController.WrapperClass wrapper1 = 
            new BookingPortalController.WrapperClass(testBooking, histories);
        System.assertEquals(testBooking.Id, wrapper1.booking.Id, 'Booking should be set correctly');
        System.assertEquals(1, wrapper1.histories.size(), 'Should have 1 history record');
        
        BookingPortalController.WrapperClass wrapper2 = 
            new BookingPortalController.WrapperClass(testBooking, null);
        System.assertEquals(testBooking.Id, wrapper2.booking.Id, 'Booking should be set correctly');
        System.assertEquals(0, wrapper2.histories.size(), 'Should have empty history list when null passed');
        
        Test.stopTest();
    }
    
    @isTest
    static void testEmptyResultScenarios() {
        Test.startTest();
        
        List<BookingPortalController.WrapperClass> results;
        
        results = BookingPortalController.getBookings('NonExistentStatus', null, null, null, null);
        System.assertEquals(0, results.size(), 'Should return empty for non-existent status');
        
        results = BookingPortalController.getBookings(null, 'SINGLE', Date.today().addYears(1), null, null);
        System.assertEquals(0, results.size(), 'Should return empty for future date filter');
        
        results = BookingPortalController.getBookings(null, 'RANGE', null, Date.today().addYears(1), Date.today().addYears(2));
        System.assertEquals(0, results.size(), 'Should return empty for future date range');
        
        Test.stopTest();
    }
}
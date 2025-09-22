public class DeliveryReminderBatch implements Database.Batchable<sObject>, Schedulable {
    
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this, 200);
    }
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date today = Date.today();
        return Database.getQueryLocator([
            SELECT Id, Consignment_Number__c, Status__c, Delivery_Address__c,
                   Logistic_Company__c, Delivery_Date__c, Contact__c, Account__c,
                   Notification_Sent_Date__c
            FROM Booking__c
            WHERE Delivery_Date__c = :today
            AND Status__c != 'Delivered'
            AND Status__c != 'Cancelled'
            AND Notification_Sent_Date__c != :today
        ]);
    }
    
    public void execute(Database.BatchableContext bc, List<Booking__c> bookings) {
        if (!bookings.isEmpty()) {
            DeliveryEmailQueueable.sendDeliveryEmails(bookings);
        }
    }
    
    public void finish(Database.BatchableContext bc) {
        System.debug('DeliveryReminderBatch completed successfully');
    }
}
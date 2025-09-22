trigger BookingTrigger on Booking__c (after insert, after update) {
    
    if (Trigger.isAfter && Trigger.isInsert) {
        BookingTriggerHandler.afterInsert(Trigger.new);
    }
    
    if (Trigger.isAfter && Trigger.isUpdate) {
        BookingTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
        BookingHistoryHandler.logBookingHistory(Trigger.oldMap, Trigger.new);
    }
}
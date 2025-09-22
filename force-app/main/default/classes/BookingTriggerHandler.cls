public class BookingTriggerHandler {
    
    public static void afterInsert(List<Booking__c> newBookings) {
        List<Id> todayDeliveryIds = new List<Id>();
        
        for (Booking__c booking : newBookings) {
            if (booking.Delivery_Date__c == Date.today() && booking.Contact__c != null) {
                todayDeliveryIds.add(booking.Id);
            }
        }
        
        if (!todayDeliveryIds.isEmpty()) {
            System.enqueueJob(new DeliveryEmailQueueable(todayDeliveryIds));
        }
    }
    
    public static void afterUpdate(List<Booking__c> newBookings, Map<Id, Booking__c> oldMap) {
        List<Id> changedToTodayIds = new List<Id>();
        
        for (Booking__c booking : newBookings) {
            Booking__c oldBooking = oldMap.get(booking.Id);
            
            if (booking.Delivery_Date__c != oldBooking.Delivery_Date__c && 
                booking.Delivery_Date__c == Date.today() && 
                booking.Contact__c != null) {
                changedToTodayIds.add(booking.Id);
            }
        }
        
        if (!changedToTodayIds.isEmpty()) {
            System.enqueueJob(new DeliveryEmailQueueable(changedToTodayIds));
        }
    }
    
}
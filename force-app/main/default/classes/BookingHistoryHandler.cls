public with sharing class BookingHistoryHandler {
    public static void logBookingHistory(Map<Id, Booking__c> oldMap, List<Booking__c> newList) {
        List<Booking_History__c> histories = new List<Booking_History__c>();
        Id currentUserId = UserInfo.getUserId();
        String currentUserName = UserInfo.getName();
        
        for (Booking__c newB : newList) {
            Booking__c oldB = oldMap.get(newB.Id);
            
            if (oldB.Status__c != newB.Status__c) {
                histories.add(new Booking_History__c(
                    Booking__c = newB.Id,
                    Field_Changed__c = 'Status',
                    Old_Value__c = oldB.Status__c,
                    New_Value__c = newB.Status__c,
                    Changed_By__c = currentUserId,  
                    Changed_By_Name__c = currentUserName, 
                    Change_Date__c = System.now()
                ));
            }
            
            if (oldB.Delivery_Date__c != newB.Delivery_Date__c) {
                histories.add(new Booking_History__c(
                    Booking__c = newB.Id,
                    Field_Changed__c = 'Delivery Date',
                    Old_Value__c = oldB.Delivery_Date__c != null ? String.valueOf(oldB.Delivery_Date__c) : null,
                    New_Value__c = newB.Delivery_Date__c != null ? String.valueOf(newB.Delivery_Date__c) : null,
                    Changed_By__c = currentUserId,  
                    Changed_By_Name__c = currentUserName,  
                    Change_Date__c = System.now()
                ));
            }
        }
        
        if (!histories.isEmpty()) {
            try {
                insert histories;
            } catch (Exception e) {
                System.debug('Error inserting booking history: ' + e.getMessage());
            }
        }
    }
}
public with sharing class BookingPortalController {

    @AuraEnabled(cacheable=true)
    public static List<String> getStatusPicklistValues() {
        List<String> values = new List<String>();
        Schema.DescribeFieldResult fieldResult = Booking__c.Status__c.getDescribe();
        for (Schema.PicklistEntry ple : fieldResult.getPicklistValues()) {
            values.add(ple.getValue());
        }
        return values;
    }

    @AuraEnabled(cacheable=true)
    public static List<WrapperClass> getBookings(
        String statusFilter,
        String dateRangeOption,
        Date singleDate,
        Date fromDate,
        Date toDate
    ) {

        Date today = Date.today();

        List<Booking__c> bookings = [
            SELECT Id, Consignment_Number__c, Status__c, Delivery_Date__c, Quantity__c,
                   Item_Type__c, Volume__c, Logistic_Company__c, Delivery_Address__c,
                   Account__c, Contact__c
            FROM Booking__c
            ORDER BY Delivery_Date__c DESC
        ];

        System.debug('Found ' + bookings.size() + ' bookings');

        if(statusFilter != null && statusFilter != '') {
            List<Booking__c> filtered = new List<Booking__c>();
            for(Booking__c b : bookings) {
                if(b.Status__c == statusFilter) filtered.add(b);
            }
            bookings = filtered;
            System.debug('After status filter: ' + bookings.size() + ' bookings');
        }

        if(dateRangeOption != null) {
            List<Booking__c> filteredDate = new List<Booking__c>();
            if(dateRangeOption == 'SINGLE' && singleDate != null) {
                for(Booking__c b : bookings) {
                    if(b.Delivery_Date__c == singleDate) filteredDate.add(b);
                }
            } else if(dateRangeOption == 'RANGE' && fromDate != null && toDate != null) {
                for(Booking__c b : bookings) {
                    if(b.Delivery_Date__c >= fromDate && b.Delivery_Date__c <= toDate) filteredDate.add(b);
                }
            } else if(dateRangeOption == 'THIS_WEEK') {
                Date startWeek = today.toStartOfWeek();
                Date endWeek = startWeek.addDays(6);
                for(Booking__c b : bookings) {
                    if(b.Delivery_Date__c >= startWeek && b.Delivery_Date__c <= endWeek) filteredDate.add(b);
                }
            } else if(dateRangeOption == 'THIS_MONTH') {
                for(Booking__c b : bookings) {
                    if(b.Delivery_Date__c != null && 
                       b.Delivery_Date__c.month() == today.month() &&
                       b.Delivery_Date__c.year() == today.year()) filteredDate.add(b);
                }
            }
            bookings = filteredDate;
            System.debug('After date filter: ' + bookings.size() + ' bookings');
        }

        Map<Id, List<Booking_History__c>> historyMap = new Map<Id, List<Booking_History__c>>();
        if(!bookings.isEmpty()) {
            for(Booking_History__c bh : [
                SELECT Id, Booking__c, Field_Changed__c, Old_Value__c, New_Value__c, Change_Date__c, Changed_By__c, Changed_By_Name__c
                FROM Booking_History__c
                WHERE Booking__c IN :bookings
                ORDER BY Change_Date__c DESC
            ]) {
                if(!historyMap.containsKey(bh.Booking__c)) {
                    historyMap.put(bh.Booking__c, new List<Booking_History__c>());
                }
                historyMap.get(bh.Booking__c).add(bh);
            }
        }

        List<WrapperClass> results = new List<WrapperClass>();
        for(Booking__c b : bookings) {
            results.add(new WrapperClass(b, historyMap.get(b.Id)));
        }

        System.debug('Returning ' + results.size() + ' booking wrappers');
        return results;
    }

    public class WrapperClass {
        @AuraEnabled public Booking__c booking { get; set; }
        @AuraEnabled public List<Booking_History__c> histories { get; set; }

        public WrapperClass(Booking__c b, List<Booking_History__c> h) {
            this.booking = b;
            this.histories = (h == null) ? new List<Booking_History__c>() : h;
        }
    }
}
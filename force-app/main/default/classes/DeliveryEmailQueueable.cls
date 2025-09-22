public class DeliveryEmailQueueable implements Queueable {
    private Set<Id> bookingIds;
    
    public DeliveryEmailQueueable(Set<Id> bookingIds) {
        System.debug('DeliveryEmailQueueable Constructor (Set) called with bookingIds: ' + bookingIds);
        this.bookingIds = bookingIds;
    }
    
    public DeliveryEmailQueueable(List<Id> bookingIdsList) {
        System.debug('DeliveryEmailQueueable Constructor (List) called with bookingIdsList: ' + bookingIdsList);
        this.bookingIds = new Set<Id>(bookingIdsList);
    }
    
    public void execute(QueueableContext qc) {
        System.debug('Queueable execute started. bookingIds: ' + bookingIds);
        if (bookingIds != null && !bookingIds.isEmpty()) {
            List<Booking__c> bookings = [
                SELECT Id, Consignment_Number__c, Status__c, Delivery_Address__c,
                       Logistic_Company__c, Delivery_Date__c, Contact__c, Account__c,
                       Notification_Sent_Date__c
                FROM Booking__c
                WHERE Id IN :bookingIds
            ];
            System.debug('Bookings queried: ' + bookings);

            if (!bookings.isEmpty()) {
                sendDeliveryEmails(bookings);
            } else {
                System.debug('No bookings found for given IDs.');
            }
        } else {
            System.debug('No bookingIds provided.');
        }
        System.debug('Queueable execute finished.');
    }
    
    public static void sendDeliveryEmails(List<Booking__c> bookings) {
        System.debug('sendDeliveryEmails called for bookings: ' + bookings);
        Date processDate = Date.today();
        System.debug('Process Date: ' + processDate);
        
        Set<Id> accountIds = new Set<Id>();
        Set<Id> contactIds = new Set<Id>();
        for (Booking__c b : bookings) {
            if (b.Account__c != null) accountIds.add(b.Account__c);
            if (b.Contact__c != null) contactIds.add(b.Contact__c);
        }
        System.debug('Account IDs collected: ' + accountIds);
        System.debug('Contact IDs collected: ' + contactIds);

        Map<Id, List<Id>> accountToContacts = new Map<Id, List<Id>>();
        if (!accountIds.isEmpty()) {
            for (AccountContactRelation acr : [
                SELECT AccountId, ContactId, Contact.Email
                FROM AccountContactRelation
                WHERE AccountId IN :accountIds AND IsActive = true
            ]) {
                if (!accountToContacts.containsKey(acr.AccountId)) {
                    accountToContacts.put(acr.AccountId, new List<Id>());
                }
                if (acr.ContactId != null) accountToContacts.get(acr.AccountId).add(acr.ContactId);
            }
        }
        System.debug('Account to Contacts map: ' + accountToContacts);

        Map<Id, Contact> contactsMap = new Map<Id, Contact>();
        if (!contactIds.isEmpty()) {
            for (Contact c : [SELECT Id, Email FROM Contact WHERE Id IN :contactIds AND Email != null]) {
                contactsMap.put(c.Id, c);
            }
        }
        System.debug('Contacts map: ' + contactsMap);

        List<Booking__c> toUpdate = new List<Booking__c>();
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (Booking__c b : bookings) {
            Boolean isValid =
                b.Delivery_Date__c == processDate &&
                b.Status__c != 'Delivered' &&
                b.Status__c != 'Cancelled' &&
                b.Notification_Sent_Date__c != processDate;

            System.debug('Processing Booking: ' + b.Id + ', isValid: ' + isValid);
            if (!isValid) continue;

            Set<String> emailSet = new Set<String>();
            if (b.Contact__c != null && contactsMap.containsKey(b.Contact__c)) {
                emailSet.add(contactsMap.get(b.Contact__c).Email);
            }
            if (accountToContacts.containsKey(b.Account__c)) {
                for (Id cid : accountToContacts.get(b.Account__c)) {
                    if (contactsMap.containsKey(cid)) emailSet.add(contactsMap.get(cid).Email);
                }
            }
            System.debug('Email recipients for Booking ' + b.Id + ': ' + emailSet);

            if (emailSet.isEmpty()) continue;

            String subject = 'Delivery Notification — ' + b.Consignment_Number__c;
            String body = 'Consignment: ' + b.Consignment_Number__c + '\n' +
                          'Status: ' + b.Status__c + '\n' +
                          'Delivery Address: ' + b.Delivery_Address__c + '\n' +
                          'Logistic Company: ' + b.Logistic_Company__c + '\n' +
                          'Delivery Date: ' + String.valueOf(b.Delivery_Date__c);
            
            List<OrgWideEmailAddress> oweaList = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'divyayyappan2000@gmail.com' LIMIT 1];
            System.debug('OrgWideEmailAddress queried: ' + oweaList);

            for (String addr : emailSet) {
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(new String[]{ addr });
                mail.setSubject(subject);
                mail.setPlainTextBody(body);
                if (!oweaList.isEmpty()) { mail.setOrgWideEmailAddressId(oweaList[0].Id); }
                emails.add(mail);
            }

            b.Notification_Sent_Date__c = processDate;
            toUpdate.add(b);
        }

        System.debug('Emails to send: ' + emails);
        System.debug('Bookings to update: ' + toUpdate);

        if (!emails.isEmpty()) {
            try {
                Messaging.sendEmail(emails);
                System.debug('Emails sent successfully.');
            } catch (Exception e) {
                System.debug('Error sending emails: ' + e.getMessage());
            }
        }

        if (!toUpdate.isEmpty()) {
            try {
                update toUpdate;
                System.debug('Bookings updated successfully.');
            } catch (Exception e) {
                System.debug('Error updating bookings: ' + e.getMessage());
            }
        }
        System.debug('sendDeliveryEmails finished.');
    }
}
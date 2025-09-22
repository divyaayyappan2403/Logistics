import { LightningElement, track } from 'lwc';
import getBookings from '@salesforce/apex/BookingPortalController.getBookings';
import getStatusPicklistValues from '@salesforce/apex/BookingPortalController.getStatusPicklistValues';

export default class BookingPortal extends LightningElement {
    @track bookings = [];
    @track error;
    @track isLoading = false;

    statusFilter = '';
    dateRangeOption = null;
    singleDate = null;
    fromDate = null;
    toDate = null;

    statusOptions = [];
    dateRangeOptions = [
        { label: 'All Dates', value: null },
        { label: 'Single Date', value: 'SINGLE' },
        { label: 'Custom Range', value: 'RANGE' },
        { label: 'This Week', value: 'THIS_WEEK' },
        { label: 'This Month', value: 'THIS_MONTH' }
    ];

    connectedCallback() {
        this.loadStatusOptions();
        this.loadBookings(); 
    }

    loadStatusOptions() {
        getStatusPicklistValues()
            .then(result => {
                this.statusOptions = [{ label: 'All', value: '' }];
                result.forEach(val => {
                    this.statusOptions.push({ label: val, value: val });
                });
            })
            .catch(error => {
                this.error = error;
            });
    }

    loadBookings() {
        this.isLoading = true;
        this.error = undefined;

        getBookings({
            statusFilter: this.statusFilter || null,
            dateRangeOption: this.dateRangeOption,
            singleDate: this.singleDate,
            fromDate: this.fromDate,
            toDate: this.toDate
        })
            .then(result => {
                console.log('Raw result from Apex:', result);
                console.log('Number of results:', result ? result.length : 0);
                this.bookings = result.map(item => ({
                    ...item,
                    displayLabel: `${item.booking.Consignment_Number__c} - ${item.booking.Status__c}`,
                    showHistory: false,
                    formattedDeliveryDate: this.formatDate(item.booking.Delivery_Date__c),
                    // Add status CSS class based on the actual status from Apex
                    statusClass: this.getStatusClass(item.booking.Status__c),
                    formattedHistories: item.histories ? item.histories
                        .filter(h => h.Field_Changed__c === 'Status' || h.Field_Changed__c === 'Delivery Date')
                        .map(h => ({
                            ...h,
                            formattedChangeDate: this.formatDateTime(h.Change_Date__c)
                        })) : []
                }));
                this.error = undefined;
            })
            .catch(error => {
                this.error = error;
                this.bookings = [];
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleStatusChange(event) {
        this.statusFilter = event.detail.value;
    }

    handleDateRangeChange(event) {
        this.dateRangeOption = event.detail.value;
        this.singleDate = null;
        this.fromDate = null;
        this.toDate = null;
    }

    handleSingleDate(event) {
        this.singleDate = event.target.value;
    }

    handleFromDate(event) {
        this.fromDate = event.target.value;
    }

    handleToDate(event) {
        this.toDate = event.target.value;
    }

    handleApplyFilters() {
        this.loadBookings();
    }

    handleClearFilters() {
        this.statusFilter = '';
        this.dateRangeOption = null;
        this.singleDate = null;
        this.fromDate = null;
        this.toDate = null;

        const statusCombo = this.template.querySelector('lightning-combobox[name="statusFilter"]');
        const dateCombo = this.template.querySelector('lightning-combobox[name="dateRangeFilter"]');

        if (statusCombo) statusCombo.value = '';
        if (dateCombo) dateCombo.value = null;

        this.loadBookings();
    }

    toggleHistory(event) {
        const bookingId = event.target.dataset.bookingId;

        this.bookings = this.bookings.map(booking => {
            if (booking.booking.Id === bookingId) {
                return {
                    ...booking,
                    showHistory: !booking.showHistory
                };
            }
            return booking;
        });
    }

    get showSingleDate() {
        return this.dateRangeOption === 'SINGLE';
    }

    get showCustomRange() {
        return this.dateRangeOption === 'RANGE';
    }

    get hasBookings() {
        return this.bookings && this.bookings.length > 0;
    }

    get noBookingsMessage() {
        if (this.isLoading) return 'Loading...';
        if (this.error) return 'Error loading bookings';
        return 'No bookings found';
    }

    getStatusClass(status) {
        if (!status) return 'status-default';

        const normalizedStatus = status.toLowerCase()
            .replace(/\s+/g, '-')
            .replace(/[^a-z0-9-]/g, '')
            .replace(/-+/g, '-');

        return `status-${normalizedStatus}`;
    }

    formatDate(dateString) {
        if (!dateString) return '';
        try {
            const date = new Date(dateString);
            return date.toLocaleDateString('en-US', {
                weekday: 'short',
                year: 'numeric',
                month: 'short',
                day: 'numeric'
            });
        } catch (e) {
            return dateString;
        }
    }

    formatDateTime(dateTimeString) {
        if (!dateTimeString) return '';
        try {
            const date = new Date(dateTimeString);
            return date.toLocaleDateString('en-US', {
                year: 'numeric',
                month: 'short',
                day: 'numeric',
                hour: '2-digit',
                minute: '2-digit'
            });
        } catch (e) {
            return dateTimeString;
        }
    }
}
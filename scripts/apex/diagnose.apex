// Describe the Monthly_Revenue__c field to find its type
Schema.DescribeFieldResult fr = Account.Monthly_Revenue__c.getDescribe();
System.debug('Type: ' + fr.getType() + ' | Label: ' + fr.getLabel() + ' | Nillable: ' + fr.isNillable());

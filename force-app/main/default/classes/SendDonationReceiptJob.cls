public class SendDonationReceiptJob implements Queueable, Database.AllowsCallouts {
    private List<Id> oppIds;

    public SendDonationReceiptJob(List<Id> oppIds) {
        this.oppIds = oppIds;
    }

    public void execute(QueueableContext context) {
        List<Opportunity> oppList = [
            SELECT Id, Name, AccountId, Amount, CloseDate
            FROM Opportunity
            WHERE Id IN :oppIds
        ];

        Set<Id> accountIds = new Set<Id>();
        for (Opportunity opp : oppList) {
            if (opp.AccountId != null) {
                accountIds.add(opp.AccountId);
            }
        }

        Map<Id, Account> accMap = new Map<Id, Account>(
            [SELECT Id, Name, PersonEmail, IsPersonAccount, PersonContactId
                 FROM Account
                 WHERE Id IN :accountIds AND IsPersonAccount = true]
        );
        EmailTemplate template = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'DonationReceiptTemplate' LIMIT 1];

        for (Opportunity opp : oppList) {
            Account acc = accMap.get(opp.AccountId);
            if (acc == null || acc.PersonEmail == null) continue;
            Blob pdfBlob;
            if (!Test.isRunningTest()) {
                PageReference pdf = Page.DonationReceiptPage;
                pdf.getParameters().put('oppid', opp.Id);
                pdfBlob = pdf.getContentAsPDF();
            } else {
                // Dummy PDF content for testing
                pdfBlob = Blob.valueOf('Test PDF content');
            }
           

            // Email
            /*Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
            attachment.setFileName('Spendenbescheinigung_' + opp.Name + '.pdf');
            attachment.setBody(pdfBlob);
            attachment.setContentType('application/pdf');*/
            ContentVersion cv = new ContentVersion();
            cv.VersionData = pdfBlob;
            cv.Title = 'Spendenbescheinigung_' + opp.Name;
            cv.PathOnClient = 'Spendenbescheinigung_' + opp.Name + '.pdf';
            cv.Description = 'Spendenbescheinigung_' + opp.Name;
            cv.isMajorVersion = true;
            insert cv;


            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            /*mail.setToAddresses(new String[] { acc.PersonEmail });
            mail.setSubject('Ihre Spendenbescheinigung - ' + acc.Name);
            String emailBody = 'Sehr geehrte/r ' + acc.Name +',\n\n' +
            'Ich möchte mich von ganzem Herzen bei dir für deine großzügige Spende an SELF am '+ DateTime.newInstance(opp.CloseDate.year(), opp.CloseDate.month(), opp.CloseDate.day()).format('dd.MM.yyyy') +' bedanken.\n' +
            'Deine Unterstützung ist von unschätzbarem Wert und wird einen direkten positiven Einfluss haben.\n' +
            'Mit deiner Hilfe unterstützen wir benachteiligte Gruppen in Kamerun u.a. durch Bildungsangebote, Trainings und Notfallhilfe,\n' +
            'um sich selbst eine Zukunft aufzubauen.\n\n' +
            
            'Gerne stellen wir dir eine Spendenbescheinigung für steuerliche Zwecke aus. Bitte teile mir dazu deine vollständige Adresse mit.\n\n' +
            
            'Nochmals vielen herzlichen Dank für dein Vertrauen und deine Großzügigkeit. Ohne Menschen wie dich wäre unsere Arbeit nicht möglich.\n\n' +
            
            'Viele Grüße\n' +
            'Terence Viban\n' +
            'CEO & Founder';*
            mail.setPlainTextBody(emailBody);
            mail.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });*/
            mail.setTemplateId(template.Id);
            mail.setTargetObjectId(acc.PersonContactId); // Must be a Contact or Person Account
            mail.setWhatId(opp.Id); // Related to Opportunity for merge fields
            mail.setSaveAsActivity(true);
            mail.setEntityAttachments(new list<Id> {cv.Id});
            //mail.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });

            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        }
    }
}
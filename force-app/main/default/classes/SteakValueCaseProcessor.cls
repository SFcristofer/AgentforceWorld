public without sharing class SteakValueCaseProcessor {

    @InvocableMethod(label='[Premium] Crear Caso de Soporte' description='Crea un caso de soporte vinculándolo automáticamente con el cliente mediante su sesión de mensajería')
    public static List<CaseOutput> createCase(List<CaseRequest> requests) {
        List<CaseOutput> outputs = new List<CaseOutput>();
        Id fallbackAccountId = '001WD00000o0USnYAM'; // Cuenta de Respaldo

        for (CaseRequest req : requests) {
            CaseOutput out = new CaseOutput();
            try {
                Id finalContactId = null;
                Id finalAccountId = fallbackAccountId;
                String customerName = 'Invitado';

                // 1. RESOLUCIÓN DE IDENTIDAD (Misma lógica que Órdenes para consistencia)
                if (String.isNotBlank(req.routableId)) {
                    List<MessagingSession> sessions = [
                        SELECT MessagingEndUser.MessagingPlatformKey, MessagingEndUser.Name 
                        FROM MessagingSession WHERE Id = :req.routableId LIMIT 1
                    ];

                    if (!sessions.isEmpty()) {
                        String phone = sessions[0].MessagingEndUser.MessagingPlatformKey;
                        String searchPhone = phone.contains(':') ? phone.split(':')[1] : phone;

                        List<Contact> contacts = [
                            SELECT Id, AccountId, Name FROM Contact 
                            WHERE (Phone LIKE :('%' + searchPhone + '%') OR MobilePhone LIKE :('%' + searchPhone + '%'))
                            LIMIT 1
                        ];

                        if (!contacts.isEmpty()) {
                            finalContactId = contacts[0].Id;
                            finalAccountId = contacts[0].AccountId;
                            customerName = contacts[0].Name;
                        } else {
                            customerName = sessions[0].MessagingEndUser.Name;
                        }
                    }
                }

                // 2. CREACIÓN DEL CASO
                Case newCase = new Case();
                newCase.ContactId = finalContactId;
                newCase.AccountId = finalAccountId;
                newCase.Subject = String.isNotBlank(req.subject) ? req.subject : 'Solicitud de Asistencia - ' + customerName;
                newCase.Description = req.description;
                newCase.Origin = 'Chat';
                newCase.Priority = String.isNotBlank(req.priority) ? req.priority : 'Medium';
                newCase.Status = 'New';
                insert newCase;

                // 3. RESPUESTA
                Case createdCase = [SELECT CaseNumber FROM Case WHERE Id = :newCase.Id];
                out.isSuccess = true;
                out.caseNumber = createdCase.CaseNumber;
                out.caseId = newCase.Id;
                out.message = 'He registrado tu solicitud, ' + customerName + '. El número de caso es #' + out.caseNumber + '. Un experto se pondrá en contacto contigo pronto.';

            } catch (Exception e) {
                out.isSuccess = false;
                out.message = 'Lo siento, hubo un error al crear el caso: ' + e.getMessage();
            }
            outputs.add(out);
        }
        return outputs;
    }

    public class CaseRequest {
        @InvocableVariable(label='Descripción del Problema' required=true)
        public String description;
        
        @InvocableVariable(label='Asunto' required=false)
        public String subject;

        @InvocableVariable(label='Prioridad (Low, Medium, High)' required=false)
        public String priority;

        @InvocableVariable(label='ID de Sesión (RoutableId)' required=false)
        public String routableId;
    }

    public class CaseOutput {
        @InvocableVariable(label='¿Éxito?')
        public Boolean isSuccess;
        
        @InvocableVariable(label='Mensaje para el Cliente')
        public String message;

        @InvocableVariable(label='Número de Caso')
        public String caseNumber;

        @InvocableVariable(label='ID del Caso')
        public String caseId;
    }
}
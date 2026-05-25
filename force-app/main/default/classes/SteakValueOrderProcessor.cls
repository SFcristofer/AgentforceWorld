public without sharing class SteakValueOrderProcessor {

    @InvocableMethod(label='[Premium] Procesar Nueva Orden' description='Crea una orden profesional identificando al cliente por su sesión de mensajería (WhatsApp/Web)')
    public static List<OrderOutput> processOrder(List<OrderRequest> requests) {
        List<OrderOutput> outputs = new List<OrderOutput>();
        
        Id pricebookId = '01sWD000001sNzyYAE'; // SteakValue Price Book
        Id fallbackAccountId = '001WD00000o0USnYAM'; // Cuenta de Respaldo

        for (OrderRequest req : requests) {
            OrderOutput out = new OrderOutput();
            try {
                // 1. RESOLUCIÓN DE IDENTIDAD (The "100% Functional" Part)
                Id finalAccountId = fallbackAccountId;
                String customerLogName = 'Invitado';

                if (String.isNotBlank(req.routableId)) {
                    // Obtenemos el número de teléfono o ID de plataforma
                    List<MessagingSession> sessions = [
                        SELECT MessagingEndUserId, MessagingEndUser.MessagingPlatformKey, MessagingEndUser.Name 
                        FROM MessagingSession WHERE Id = :req.routableId LIMIT 1
                    ];

                    if (!sessions.isEmpty()) {
                        String phone = sessions[0].MessagingEndUser.MessagingPlatformKey;
                        // WhatsApp suele venir como "whatsapp:+521..." o solo el número
                        String searchPhone = phone.contains(':') ? phone.split(':')[1] : phone;

                        // Buscamos un contacto que coincida con ese teléfono
                        List<Contact> contacts = [
                            SELECT AccountId, Name FROM Contact 
                            WHERE (Phone LIKE :('%' + searchPhone + '%') OR MobilePhone LIKE :('%' + searchPhone + '%'))
                            AND AccountId != null LIMIT 1
                        ];

                        if (!contacts.isEmpty()) {
                            finalAccountId = contacts[0].AccountId;
                            customerLogName = contacts[0].Name;
                        } else {
                            customerLogName = sessions[0].MessagingEndUser.Name + ' (Nuevo)';
                        }
                    }
                }

                // 2. CREACIÓN DE CABECERA DE ORDEN
                Order newOrder = new Order();
                newOrder.AccountId = finalAccountId;
                newOrder.Pricebook2Id = pricebookId;
                newOrder.EffectiveDate = Date.today();
                newOrder.Status = 'Draft';
                newOrder.Description = 'Generada por Agentforce para: ' + customerLogName;
                insert newOrder;

                // 3. OBTENER PRECIO Y PRODUCTO
                PricebookEntry pbe = [SELECT Id, UnitPrice FROM PricebookEntry 
                                     WHERE Pricebook2Id = :pricebookId AND Product2Id = :req.productId 
                                     AND IsActive = true LIMIT 1];

                // 4. CREAR LÍNEA DE ORDEN (OrderItem)
                OrderItem item = new OrderItem();
                item.OrderId = newOrder.Id;
                item.Product2Id = req.productId;
                item.PricebookEntryId = pbe.Id;
                item.Quantity = (req.quantity != null && req.quantity > 0) ? req.quantity : 1;
                item.UnitPrice = pbe.UnitPrice;
                insert item;

                // 5. RESPUESTA FINAL
                Order finalOrder = [SELECT OrderNumber FROM Order WHERE Id = :newOrder.Id];
                out.isSuccess = true;
                out.orderNumber = finalOrder.OrderNumber;
                out.orderId = newOrder.Id;
                out.message = '¡Excelente elección, ' + customerLogName + '! Tu orden #' + out.orderNumber + ' ha sido generada y está lista para ser procesada.';

            } catch (Exception e) {
                out.isSuccess = false;
                out.message = 'Lo siento, hubo un detalle técnico al generar la orden: ' + e.getMessage();
            }
            outputs.add(out);
        }
        return outputs;
    }

    public class OrderRequest {
        @InvocableVariable(label='ID de Producto' required=true)
        public String productId;
        
        @InvocableVariable(label='Cantidad' required=true)
        public Integer quantity;

        @InvocableVariable(label='ID de Sesión (RoutableId)' required=false)
        public String routableId;
    }

    public class OrderOutput {
        @InvocableVariable(label='¿Éxito?')
        public Boolean isSuccess;
        
        @InvocableVariable(label='Mensaje para el Cliente')
        public String message;

        @InvocableVariable(label='Número de Orden')
        public String orderNumber;

        @InvocableVariable(label='ID de la Orden')
        public String orderId;
    }
}
public without sharing class SteakValueOrderAction {

    @InvocableMethod(label='Generar Orden de SteakValue' description='Crea una orden borrador directamente desde la conversación del Agente')
    public static List<OrderResult> createOrder(List<OrderInput> inputs) {
        List<OrderResult> results = new List<OrderResult>();
        
        Id pricebookId = '01sWD000001sNzyYAE'; // SteakValue Price Book
        // Cuenta genérica para ventas rápidas si no se identifica al usuario
        Id fallbackAccountId = '001WD00000o0USnYAM'; 

        for (OrderInput input : inputs) {
            OrderResult res = new OrderResult();
            try {
                // 1. Identificar Cuenta (vía Sesión de Mensajería)
                Id accountId = fallbackAccountId;
                if (String.isNotBlank(input.routableId)) {
                    List<MessagingSession> sessions = [SELECT EndUserContact.AccountId FROM MessagingSession WHERE Id = :input.routableId LIMIT 1];
                    if (!sessions.isEmpty() && sessions[0].EndUserContact.AccountId != null) {
                        accountId = sessions[0].EndUserContact.AccountId;
                    }
                }

                // 2. Crear la Orden
                Order newOrder = new Order();
                newOrder.AccountId = accountId;
                newOrder.Pricebook2Id = pricebookId;
                newOrder.EffectiveDate = Date.today();
                newOrder.Status = 'Draft';
                newOrder.Description = 'Generada por Agentforce - SteakValue Service Agent';
                insert newOrder;

                // 3. Obtener el precio del producto
                PricebookEntry pbe = [SELECT Id, UnitPrice FROM PricebookEntry 
                                     WHERE Pricebook2Id = :pricebookId AND Product2Id = :input.productId 
                                     AND IsActive = true LIMIT 1];

                // 4. Crear el Ítem de la Orden
                OrderItem item = new OrderItem();
                item.OrderId = newOrder.Id;
                item.Product2Id = input.productId;
                item.PricebookEntryId = pbe.Id;
                item.Quantity = input.quantity != null ? input.quantity : 1;
                item.UnitPrice = pbe.UnitPrice;
                insert item;

                // 5. Preparar Respuesta
                Order newlyCreatedOrder = [SELECT OrderNumber FROM Order WHERE Id = :newOrder.Id];
                res.orderId = newOrder.Id;
                res.orderNumber = newlyCreatedOrder.OrderNumber;
                res.isSuccess = true;
                res.message = '¡Éxito! Se ha generado la orden #' + res.orderNumber + ' en estado borrador.';

            } catch (Exception e) {
                res.isSuccess = false;
                res.message = 'Error al crear la orden: ' + e.getMessage();
            }
            results.add(res);
        }
        return results;
    }

    public class OrderInput {
        @InvocableVariable(label='ID de Producto' required=true)
        public String productId;
        
        @InvocableVariable(label='Cantidad' required=true)
        public Integer quantity;

        @InvocableVariable(label='ID de Sesión (RoutableId)' required=false)
        public String routableId;
    }

    public class OrderResult {
        @InvocableVariable(label='¿Fue exitoso?')
        public Boolean isSuccess;
        
        @InvocableVariable(label='Mensaje de Confirmación')
        public String message;

        @InvocableVariable(label='ID de la Orden')
        public String orderId;

        @InvocableVariable(label='Número de Orden')
        public String orderNumber;
    }
}
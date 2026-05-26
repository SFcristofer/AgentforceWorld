public without sharing class SteakValueOrderProcessor {

    @InvocableMethod(label='[Premium] Gestionar Orden Multi-Producto' description='Añade productos a una orden existente o crea una nueva, agrupándolos por sesión')
    public static List<OrderOutput> processOrder(List<OrderRequest> requests) {
        List<OrderOutput> outputs = new List<OrderOutput>();
        Id pricebookId = '01sWD000001sNzyYAE'; 
        Id fallbackAccountId = '001WD00000o0USnYAM'; 

        for (OrderRequest req : requests) {
            OrderOutput out = new OrderOutput();
            try {
                // 1. Identificación del Cliente
                Id finalAccountId = fallbackAccountId;
                if (String.isNotBlank(req.routableId)) {
                    List<MessagingSession> sessions = [SELECT MessagingEndUser.MessagingPlatformKey FROM MessagingSession WHERE Id = :req.routableId LIMIT 1];
                    if (!sessions.isEmpty()) {
                        String phone = sessions[0].MessagingEndUser.MessagingPlatformKey;
                        String searchPhone = phone.contains(':') ? phone.split(':')[1] : phone;
                        List<Contact> contacts = [SELECT AccountId FROM Contact WHERE (Phone LIKE :('%' + searchPhone + '%') OR MobilePhone LIKE :('%' + searchPhone + '%')) LIMIT 1];
                        if (!contacts.isEmpty()) finalAccountId = contacts[0].AccountId;
                    }
                }

                // BUSQUEDA SEGURA DE ORDEN ABIERTA (Hoy, misma cuenta, estado Draft)
                List<Order> openOrders = [SELECT Id, OrderNumber FROM Order 
                                         WHERE AccountId = :finalAccountId 
                                         AND Status = 'Draft' 
                                         AND CreatedDate = TODAY
                                         ORDER BY CreatedDate DESC LIMIT 1];
                
                Order currentOrder;
                if (!openOrders.isEmpty()) {
                    currentOrder = openOrders[0];
                } else {
                    currentOrder = new Order();
                    currentOrder.AccountId = finalAccountId;
                    currentOrder.Pricebook2Id = pricebookId;
                    currentOrder.EffectiveDate = Date.today();
                    currentOrder.Status = 'Draft';
                    currentOrder.Description = 'Sesión: ' + req.routableId;
                    insert currentOrder;
                }

                // 2. Gestión de Líneas de Producto
                PricebookEntry pbe = [SELECT Id, UnitPrice FROM PricebookEntry 
                                     WHERE Pricebook2Id = :pricebookId AND Product2Id = :req.productId 
                                     AND IsActive = true LIMIT 1];

                List<OrderItem> existingItems = [SELECT Id, Quantity FROM OrderItem 
                                                WHERE OrderId = :currentOrder.Id 
                                                AND Product2Id = :req.productId LIMIT 1];

                if (!existingItems.isEmpty()) {
                    existingItems[0].Quantity += (req.quantity != null && req.quantity > 0) ? req.quantity : 1;
                    update existingItems[0];
                } else {
                    OrderItem item = new OrderItem();
                    item.OrderId = currentOrder.Id;
                    item.Product2Id = req.productId;
                    item.PricebookEntryId = pbe.Id;
                    item.Quantity = (req.quantity != null && req.quantity > 0) ? req.quantity : 1;
                    item.UnitPrice = pbe.UnitPrice;
                    insert item;
                }

                // 3. Totales y Respuesta
                List<AggregateResult> totals = [SELECT SUM(TotalPrice) total FROM OrderItem WHERE OrderId = :currentOrder.Id];
                Decimal totalOrder = (totals[0].get('total') != null) ? (Decimal)totals[0].get('total') : 0;
                
                out.isSuccess = true;
                out.orderNumber = currentOrder.OrderNumber != null ? currentOrder.OrderNumber : [SELECT OrderNumber FROM Order WHERE Id = :currentOrder.Id].OrderNumber;
                out.orderId = currentOrder.Id;
                out.message = '¡Añadido con éxito! Tu orden #' + out.orderNumber + ' ahora tiene un total de $' + totalOrder.setScale(2) + '. ¿Gusta agregar algo más o ya es todo?';

            } catch (Exception e) {
                out.isSuccess = false;
                out.message = 'Detalle al procesar la orden: ' + e.getMessage();
            }
            outputs.add(out);
        }
        return outputs;
    }

    public class OrderRequest {
        @InvocableVariable(label='ID de Producto' required=true) public String productId;
        @InvocableVariable(label='Cantidad' required=true) public Integer quantity;
        @InvocableVariable(label='ID de Sesión (RoutableId)' required=false) public String routableId;
    }

    public class OrderOutput {
        @InvocableVariable(label='¿Éxito?') public Boolean isSuccess;
        @InvocableVariable(label='Mensaje para el Cliente') public String message;
        @InvocableVariable(label='Número de Orden') public String orderNumber;
        @InvocableVariable(label='ID de la Orden') public String orderId;
    }
}
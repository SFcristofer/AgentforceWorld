public without sharing class SteakValueCartAction {

    @InvocableMethod(label='Agregar al Carrito de SteakValue' description='Añade un producto específico al carrito de compras del usuario en la tienda B2B')
    public static List<ActionResult> addToCart(List<ActionInput> inputs) {
        List<ActionResult> results = new List<ActionResult>();
        
        // IDs configurados para tu Org
        Id webStoreId = '0ZEWD0000009XrB4AU'; 
        // ID de cuenta efectiva (En una implementación real, esto vendría del contexto del usuario)
        Id effectiveAccountId = '001V500000WzTIqIAN'; 

        for (ActionInput input : inputs) {
            ActionResult res = new ActionResult();
            try {
                ConnectApi.CartItemInput cartInput = new ConnectApi.CartItemInput();
                cartInput.productId = input.productId;
                cartInput.quantity = String.valueOf(input.quantity);
                cartInput.type = ConnectApi.CartItemType.PRODUCT;

                // Añadimos al carrito activo ("current")
                ConnectApi.CartItem cartItem = ConnectApi.CommerceCart.addItemToCart(webStoreId, effectiveAccountId, 'current', cartInput);
                
                res.isSuccess = true;
                res.message = '¡Éxito! He añadido ' + input.quantity + ' unidad(es) al carrito. ¿Deseas algo más para tu parrillada?';
            } catch (Exception e) {
                res.isSuccess = false;
                res.message = 'Hubo un detalle al agregar al carrito: ' + e.getMessage();
            }
            results.add(res);
        }
        return results;
    }

    public class ActionInput {
        @InvocableVariable(label='ID del Producto' description='El ID único del producto a añadir' required=true)
        public String productId;
        @InvocableVariable(label='Cantidad' description='Número de unidades o kilos a añadir' required=true)
        public Integer quantity;
    }

    public class ActionResult {
        @InvocableVariable(label='¿Fue exitoso?')
        public Boolean isSuccess;
        @InvocableVariable(label='Mensaje de Confirmación')
        public String message;
    }
}

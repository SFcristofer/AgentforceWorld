public without sharing class SteakValueCommerceSearch {

    @InvocableMethod(label='Buscar Productos con Precios Detallados' description='Busca productos en la tienda y devuelve todas las opciones de precio disponibles con sus imágenes')
    public static List<ActionResult> search(List<ActionInput> inputs) {
        // ... (Mantenemos el código funcional original para la Web) ...
        return searchInternal(inputs, false);
    }

    @InvocableMethod(label='[WhatsApp] Buscar Productos Formateados' description='Busca productos y devuelve una lista de textos optimizados para WhatsApp con imágenes previsualizables')
    public static List<WhatsAppResult> searchWhatsApp(List<ActionInput> inputs) {
        List<WhatsAppResult> results = new List<WhatsAppResult>();
        List<ActionResult> rawResults = searchInternal(inputs, true);
        
        for(ActionResult ar : rawResults) {
            WhatsAppResult wr = new WhatsAppResult();
            wr.formattedMessages = new List<String>();
            for(ProductOption opt : ar.productOptions) {
                String card = '🥩 *' + opt.name + '*\n' +
                             '💰 *Precio:* ' + opt.price + '\n' +
                             '📝 ' + opt.description + '\n\n' +
                             '🖼️ *Imagen:* \n' + opt.imageUrl + '?.jpg\n\n' +
                             '🛒 *Comprar aquí:* ' + opt.productUrl;
                wr.formattedMessages.add(card);
            }
            results.add(wr);
        }
        return results;
    }

    private static List<ActionResult> searchInternal(List<ActionInput> inputs, Boolean isWhatsApp) {
        List<ActionResult> results = new List<ActionResult>();
        Id pricebookId = '01sWD000001sNzyYAE';
        
        String pathPrefix = '';
        List<Network> net = [SELECT UrlPathPrefix FROM Network WHERE Name = 'SteakValue' LIMIT 1];
        if(!net.isEmpty()) pathPrefix = net[0].UrlPathPrefix;
        String siteUrl = 'https://technovalue--steakvalue.sandbox.my.site.com/' + pathPrefix;

        for (ActionInput input : inputs) {
            String term = input.searchTerm.trim();
            if (term.endsWith('s') && term.length() > 3) term = term.substring(0, term.length() - 1);
            String queryTerm = '%' + term + '%';
            
            List<PricebookEntry> pbes = [
                SELECT Product2.Name, Product2.Description, UnitPrice, Product2Id
                FROM PricebookEntry 
                WHERE Pricebook2Id = :pricebookId AND IsActive = true 
                AND (Product2.Name LIKE :queryTerm OR Product2.Description LIKE :queryTerm OR Product2.Family LIKE :queryTerm)
                ORDER BY UnitPrice ASC LIMIT 10
            ];

            Set<Id> productIds = new Set<Id>();
            for(PricebookEntry pbe : pbes) productIds.add(pbe.Product2Id);

            Map<Id, String> productToImageMap = new Map<Id, String>();
            if(!productIds.isEmpty()) {
                List<ProductMedia> mediaList = [SELECT ProductId, ElectronicMediaId FROM ProductMedia WHERE ProductId IN :productIds];
                Set<Id> mediaIds = new Set<Id>();
                for(ProductMedia pm : mediaList) mediaIds.add(pm.ElectronicMediaId);

                if(!mediaIds.isEmpty()) {
                    String contentQuery = 'SELECT Id, ContentKey FROM ManagedContent WHERE Id IN :mediaIds';
                    Map<Id, SObject> managedContentMap = new Map<Id, SObject>(Database.query(contentQuery));
                    for(ProductMedia pm : mediaList) {
                        if(managedContentMap.containsKey(pm.ElectronicMediaId)) {
                            String key = (String)managedContentMap.get(pm.ElectronicMediaId).get('ContentKey');
                            productToImageMap.put(pm.ProductId, siteUrl + '/cms/delivery/media/' + key);
                        }
                    }
                }
            }

            ActionResult res = new ActionResult();
            res.productOptions = new List<ProductOption>();
            for (PricebookEntry pbe : pbes) {
                ProductOption opt = new ProductOption();
                opt.name = pbe.Product2.Name;
                opt.price = '$' + pbe.UnitPrice.setScale(2);
                opt.description = pbe.Product2.Description != null ? pbe.Product2.Description : 'Corte premium de SteakValue.';
                opt.imageUrl = productToImageMap.containsKey(pbe.Product2Id) ? productToImageMap.get(pbe.Product2Id) : '';
                opt.productId = pbe.Product2Id;
                opt.productUrl = siteUrl + '/product/' + pbe.Product2Id;
                res.productOptions.add(opt);
            }
            results.add(res);
        }
        return results;
    }

    public class ActionInput {
        @InvocableVariable(label='Término de búsqueda' required=true) public String searchTerm;
        @InvocableVariable(label='ID de Sesión (RoutableId)' required=false) public String routableId;
    }

    public class ActionResult {
        @InvocableVariable(label='Opciones de Productos Encontradas') public List<ProductOption> productOptions;
    }

    public class WhatsAppResult {
        @InvocableVariable(label='Mensajes Formateados') public List<String> formattedMessages;
    }

    public class ProductOption {
        @InvocableVariable public String name;
        @InvocableVariable public String price;
        @InvocableVariable public String description;
        @InvocableVariable public String imageUrl;
        @InvocableVariable public String productId;
        @InvocableVariable public String productUrl;
    }
}
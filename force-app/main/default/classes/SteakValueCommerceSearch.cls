public without sharing class SteakValueCommerceSearch {

    @InvocableMethod(label='Buscar Productos con Precios Detallados' description='Busca productos en la tienda y devuelve todas las opciones de precio disponibles con sus imágenes')
    public static List<ActionResult> search(List<ActionInput> inputs) {
        List<ActionResult> results = new List<ActionResult>();
        
        Id pricebookId = '01sWD000001sNzyYAE'; // ID verificado de tu Org
        String siteUrl = 'https://technovalue--steakvalue.sandbox.my.site.com/steakvaluevforcesite';

        for (ActionInput input : inputs) {
            ActionResult res = new ActionResult();
            res.productOptions = new List<ProductOption>();
            
            String term = input.searchTerm.trim();
            // Limpieza básica de búsqueda
            if (term.endsWith('s') && term.length() > 3) term = term.substring(0, term.length() - 1);
            String queryTerm = '%' + term + '%';
            
            // 1. Buscamos los productos en el Pricebook
            List<PricebookEntry> pbes = [
                SELECT Product2.Name, Product2.Description, UnitPrice, Product2Id, Product2.Family
                FROM PricebookEntry 
                WHERE Pricebook2Id = :pricebookId AND IsActive = true 
                AND (Product2.Name LIKE :queryTerm OR Product2.Description LIKE :queryTerm OR Product2.Family LIKE :queryTerm)
                ORDER BY UnitPrice ASC
                LIMIT 10
            ];

            Set<Id> productIds = new Set<Id>();
            for(PricebookEntry pbe : pbes) productIds.add(pbe.Product2Id);

            // 2. Mapeo de Imágenes del CMS
            Map<Id, String> productToImageMap = new Map<Id, String>();
            if(!productIds.isEmpty()) {
                List<ProductMedia> mediaList = [SELECT ProductId, ElectronicMediaId FROM ProductMedia WHERE ProductId IN :productIds];
                Set<Id> mediaIds = new Set<Id>();
                for(ProductMedia pm : mediaList) mediaIds.add(pm.ElectronicMediaId);

                if(!mediaIds.isEmpty()) {
                    // Consulta dinámica segura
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

            // 3. Construcción de Resultados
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

    public class ProductOption {
        @InvocableVariable(label='Nombre') public String name;
        @InvocableVariable(label='Precio') public String price;
        @InvocableVariable(label='Descripción') public String description;
        @InvocableVariable(label='URL de Imagen') public String imageUrl;
        @InvocableVariable(label='ID de Producto') public String productId;
        @InvocableVariable(label='URL del Producto') public String productUrl;
    }
}
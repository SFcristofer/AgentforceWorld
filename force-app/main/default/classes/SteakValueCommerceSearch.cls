public without sharing class SteakValueCommerceSearch {

    @InvocableMethod(label='Buscar Productos con Precios Detallados' description='Busca productos en la tienda y devuelve todas las opciones de precio disponibles con sus imágenes')
    public static List<ActionResult> search(List<ActionInput> inputs) {
        List<ActionResult> results = new List<ActionResult>();
        
        Id webStoreId = '0ZEWD0000009XrB4AU'; 
        Id pricebookId = '01sWD000001sNzyYAE';
        
        // Obtenemos el prefijo del sitio SteakValue de forma dinámica
        String pathPrefix = '';
        List<Network> net = [SELECT UrlPathPrefix FROM Network WHERE Name = 'SteakValue' LIMIT 1];
        if(!net.isEmpty()) pathPrefix = net[0].UrlPathPrefix;

        // Construimos la base del sitio (usando el dominio de confianza detectado)
        String siteUrl = 'https://technovalue--steakvalue.sandbox.my.site.com/' + pathPrefix;

        for (ActionInput input : inputs) {
            String queryTerm = '%' + input.searchTerm + '%';
            
            List<PricebookEntry> pbes = [
                SELECT Product2.Name, Product2.Description, UnitPrice, Product2Id
                FROM PricebookEntry 
                WHERE Pricebook2Id = :pricebookId 
                AND IsActive = true 
                AND (Product2.Name LIKE :queryTerm OR Product2.Description LIKE :queryTerm)
                ORDER BY UnitPrice ASC
                LIMIT 10
            ];

            Set<Id> productIds = new Set<Id>();
            for(PricebookEntry pbe : pbes) productIds.add(pbe.Product2Id);

            Map<Id, String> productToImageMap = new Map<Id, String>();
            if(!productIds.isEmpty()) {
                List<ProductMedia> mediaList = [
                    SELECT ProductId, ElectronicMediaId 
                    FROM ProductMedia 
                    WHERE ProductId IN :productIds
                ];
                
                Set<Id> mediaIds = new Set<Id>();
                for(ProductMedia pm : mediaList) mediaIds.add(pm.ElectronicMediaId);

                if(!mediaIds.isEmpty()) {
                    Map<Id, SObject> managedContentMap = new Map<Id, SObject>(
                        Database.query('SELECT Id, ContentKey FROM ManagedContent WHERE Id IN :mediaIds')
                    );
                    
                    for(ProductMedia pm : mediaList) {
                        if(managedContentMap.containsKey(pm.ElectronicMediaId)) {
                            String key = (String)managedContentMap.get(pm.ElectronicMediaId).get('ContentKey');
                            // Construcción robusta de la URL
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
                res.productOptions.add(opt);
            }
            results.add(res);
        }
        return results;
    }

    public class ActionInput {
        @InvocableVariable(label='Término de búsqueda' required=true)
        public String searchTerm;
    }

    public class ActionResult {
        @InvocableVariable(label='Opciones de Productos Encontradas')
        public List<ProductOption> productOptions;
    }

    public class ProductOption {
        @InvocableVariable(label='Nombre') public String name;
        @InvocableVariable(label='Precio') public String price;
        @InvocableVariable(label='Descripción') public String description;
        @InvocableVariable(label='URL de Imagen') public String imageUrl;
        @InvocableVariable(label='ID de Producto') public String productId;
    }
}

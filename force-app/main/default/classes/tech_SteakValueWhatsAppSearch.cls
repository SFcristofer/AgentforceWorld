public without sharing class tech_SteakValueWhatsAppSearch {

    @InvocableMethod(label='[WhatsApp] Buscar Productos Formateados' description='Busca productos y devuelve una lista de textos optimizados para WhatsApp con imágenes previsualizables')
    public static List<WhatsAppResult> searchWhatsApp(List<ActionInput> inputs) {
        List<WhatsAppResult> results = new List<WhatsAppResult>();
        
        Id pricebookId = '01sWD000001sNzyYAE';
        
        // Construimos la base del sitio confirmada: Dominio + Prefijo
        // Usamos el dominio que ya probamos: .sandbox.my.site.com
        String siteUrl = 'https://technovalue--steakvalue.sandbox.my.site.com/steakvaluevforcesite';

        for (ActionInput input : inputs) {
            String term = input.searchTerm.trim();
            if (term.endsWith('s') && term.length() > 3) term = term.substring(0, term.length() - 1);
            String queryTerm = '%' + term + '%';
            
            List<PricebookEntry> pbes = [
                SELECT Product2.Name, Product2.Description, UnitPrice, Product2Id
                FROM PricebookEntry 
                WHERE Pricebook2Id = :pricebookId AND IsActive = true 
                AND (Product2.Name LIKE :queryTerm OR Product2.Description LIKE :queryTerm)
                ORDER BY UnitPrice ASC LIMIT 5
            ];

            Set<Id> productIds = new Set<Id>();
            for(PricebookEntry pbe : pbes) productIds.add(pbe.Product2Id);

            Map<Id, String> productToImageMap = new Map<Id, String>();
            if(!productIds.isEmpty()) {
                List<ProductMedia> mediaList = [SELECT ProductId, ElectronicMediaId FROM ProductMedia WHERE ProductId IN :productIds];
                Set<Id> mediaIds = new Set<Id>();
                for(ProductMedia pm : mediaList) mediaIds.add(pm.ElectronicMediaId);

                if(!mediaIds.isEmpty()) {
                    // CRUCIAL: Extraemos la ContentKey del ManagedContent
                    String contentQuery = 'SELECT Id, ContentKey FROM ManagedContent WHERE Id IN :mediaIds';
                    Map<Id, SObject> managedContentMap = new Map<Id, SObject>(Database.query(contentQuery));
                    
                    for(ProductMedia pm : mediaList) {
                        if(managedContentMap.containsKey(pm.ElectronicMediaId)) {
                            String key = (String)managedContentMap.get(pm.ElectronicMediaId).get('ContentKey');
                            // Construimos la URL EXACTA que funcionó en la prueba
                            productToImageMap.put(pm.ProductId, siteUrl + '/cms/delivery/media/' + key);
                        }
                    }
                }
            }

            WhatsAppResult wr = new WhatsAppResult();
            wr.formattedMessages = new List<String>();
            for (PricebookEntry pbe : pbes) {
                String imgUrl = productToImageMap.containsKey(pbe.Product2Id) ? productToImageMap.get(pbe.Product2Id) : '';
                String description = pbe.Product2.Description != null ? pbe.Product2.Description : 'Corte premium de SteakValue.';
                
                // Formato Maestro para WhatsApp: URL de imagen sola en una línea al final
                String card = '🥩 *' + pbe.Product2.Name + '*\n' +
                             '💰 *Precio:* $' + pbe.UnitPrice.setScale(2) + '\n' +
                             '📝 ' + description + '\n\n' +
                             '🛒 *Comprar:* ' + siteUrl + '/product/' + pbe.Product2Id + '\n\n' +
                             '📸 *Imagen:* \n' + imgUrl + '?.jpg';
                wr.formattedMessages.add(card);
            }
            results.add(wr);
        }
        return results;
    }

    public class ActionInput {
        @InvocableVariable(label='Término de búsqueda' required=true) public String searchTerm;
        @InvocableVariable(label='ID de Sesión (RoutableId)' required=false) public String routableId;
    }

    public class WhatsAppResult {
        @InvocableVariable(label='Mensajes Formateados') public List<String> formattedMessages;
    }
}
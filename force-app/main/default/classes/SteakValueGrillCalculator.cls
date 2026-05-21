public without sharing class SteakValueGrillCalculator {

    @InvocableMethod(label='Calcular Paquete de Parrillada' description='Calcula la cantidad de carne necesaria para adultos y niños y sugiere productos específicos')
    public static List<ActionResult> calculate(List<ActionInput> inputs) {
        List<ActionResult> results = new List<ActionResult>();
        Id pricebookId = '01sWD000001sNzyYAE';

        for (ActionInput input : inputs) {
            Decimal multiplier = 0.35; // Normal
            if (input.hungerLevel != null && input.hungerLevel.equalsIgnoreCase('Mucha')) multiplier = 0.50;
            else if (input.hungerLevel != null && input.hungerLevel.equalsIgnoreCase('Gladiador')) multiplier = 0.70;

            // Los niños consumen el 50% de un adulto
            Decimal totalWeightKg = (input.numAdults * multiplier) + (input.numChildren * (multiplier / 2));
            
            List<PricebookEntry> items = [
                SELECT Product2.Name, UnitPrice, Product2Id 
                FROM PricebookEntry 
                WHERE Pricebook2Id = :pricebookId 
                AND IsActive = true 
                AND (Product2.Name LIKE '%Rib Eye%' OR Product2.Name LIKE '%New York%' OR Product2.Name LIKE '%Arrachera%' OR Product2.Name LIKE '%Chorizo%')
                LIMIT 4
            ];

            ActionResult res = new ActionResult();
            res.suggestedItems = new List<SuggestedItem>();
            Decimal estimate = 0;
            
            if (!items.isEmpty()) {
                Decimal weightPerItem = (totalWeightKg / items.size()).setScale(1);
                for (PricebookEntry pbe : items) {
                    SuggestedItem si = new SuggestedItem();
                    si.name = pbe.Product2.Name;
                    si.quantity = weightPerItem + ' kg';
                    si.price = '$' + (pbe.UnitPrice * weightPerItem).setScale(2);
                    estimate += (pbe.UnitPrice * weightPerItem);
                    res.suggestedItems.add(si);
                }
            }

            res.totalWeight = totalWeightKg.setScale(1) + ' kg';
            res.totalEstimate = '$' + estimate.setScale(2);
            res.recommendationText = 'Para ' + input.numAdults + ' adultos y ' + input.numChildren + ' niños con hambre ' + input.hungerLevel + 
                                   ', recomiendo comprar un total de ' + res.totalWeight + ' en crudo (considerando merma). ' +
                                   'Aquí tienes mi propuesta de menú parrillero:';
            
            results.add(res);
        }
        return results;
    }

    public class ActionInput {
        @InvocableVariable(label='Número de Adultos' description='Cantidad total de personas adultas que asistirán al evento' required=true)
        public Integer numAdults;
        @InvocableVariable(label='Número de Niños' description='Cantidad total de niños que asistirán al evento (consumen la mitad que un adulto)' required=true)
        public Integer numChildren;
        @InvocableVariable(label='Nivel de Hambre' description='Nivel de apetito de los invitados. Opciones: Normal, Mucha, Gladiador' required=true)
        public String hungerLevel;
    }

    public class ActionResult {
        @InvocableVariable(label='Texto de Recomendación' description='Mensaje personalizado resumiendo el cálculo y la propuesta')
        public String recommendationText;
        @InvocableVariable(label='Peso Total Calculado' description='Cantidad total de carne en kilogramos recomendada para comprar')
        public String totalWeight;
        @InvocableVariable(label='Presupuesto Estimado' description='Costo total aproximado basado en los precios vigentes de la tienda')
        public String totalEstimate;
        @InvocableVariable(label='Lista de Productos Sugeridos' description='Desglose detallado de los productos del catálogo que forman el paquete')
        public List<SuggestedItem> suggestedItems;
    }

    public class SuggestedItem {
        @InvocableVariable(label='Producto' description='Nombre del corte o complemento del catálogo de SteakValue')
        public String name;
        @InvocableVariable(label='Cantidad' description='Peso o unidades sugeridas para este producto específico')
        public String quantity;
        @InvocableVariable(label='Precio Estimado' description='Costo proporcional de este producto en el paquete')
        public String price;
    }
}

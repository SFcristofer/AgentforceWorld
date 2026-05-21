Id productId = '01tWD00000EUVhRYAX';
List<ProductMedia> pms = [SELECT ElectronicMediaId FROM ProductMedia WHERE ProductId = :productId AND UsageType = 'Standard' LIMIT 1];
if(!pms.isEmpty()) {
    Id mediaId = pms[0].ElectronicMediaId;
    System.debug('MEDIA_ID: ' + mediaId);
    // Intentamos obtener el objeto dinámicamente
    try {
        SObject media = Database.query('SELECT Id, Url FROM ElectronicMedia WHERE Id = \'' + mediaId + '\'');
        System.debug('MEDIA_URL: ' + media.get('Url'));
    } catch (Exception e) {
        System.debug('ERROR_ELECTRONIC_MEDIA: ' + e.getMessage());
    }
} else {
    System.debug('NO_PRODUCT_MEDIA');
}

Id webStoreId = '0ZEWD0000009XrB4AU';
Id productId = '01tWD00000EUVhRYAX';
// Buscamos un Effective Account ID válido (usualmente el del usuario actual o uno de sistema)
Id effectiveAccountId = null; 

try {
    ConnectApi.ProductDetail pd = ConnectApi.CommerceCatalog.getProduct(webStoreId, productId, null, null, null, true, true, true);
    if(pd.defaultImage != null) {
        System.debug('DEFAULT_IMAGE_URL: ' + pd.defaultImage.url);
    } else {
        System.debug('NO_DEFAULT_IMAGE');
    }
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
}

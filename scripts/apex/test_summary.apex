Id webStoreId = '0ZEWD0000009XrB4AU';
Id productId = '01tWD00000EUVhRYAX';
try {
    // getProductSummary(webstoreId, productId, effectiveAccountId)
    ConnectApi.ProductSummary ps = ConnectApi.CommerceCatalog.getProductSummary(webStoreId, productId, null);
    if(ps.defaultImage != null) {
        System.debug('SUMMARY_IMAGE_URL: ' + ps.defaultImage.url);
    } else {
        System.debug('NO_SUMMARY_IMAGE');
    }
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
}

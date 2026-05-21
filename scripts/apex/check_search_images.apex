Id webStoreId = '0ZEWD0000009XrB4AU';
Id effectiveAccountId = '001V500000WzTIqIAN'; // Usando el ID de Technovalue

ConnectApi.ProductSearchInput input = new ConnectApi.ProductSearchInput();
input.searchTerm = 'Rib Eye';

try {
    ConnectApi.ProductSearchResult result = ConnectApi.CommerceSearch.searchProducts(webStoreId, effectiveAccountId, input);
    for (ConnectApi.ProductSummary summary : result.products) {
        System.debug('PRODUCT_NAME: ' + summary.name);
        if (summary.defaultImage != null) {
            System.debug('IMAGE_URL: ' + summary.defaultImage.url);
        } else {
            System.debug('NO_IMAGE');
        }
    }
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
}

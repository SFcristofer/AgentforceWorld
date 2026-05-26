String searchTerm = 'Rib Eye';
SteakValueCommerceSearch.ActionInput input = new SteakValueCommerceSearch.ActionInput();
input.searchTerm = searchTerm;
List<SteakValueCommerceSearch.ActionResult> results = SteakValueCommerceSearch.search(new List<SteakValueCommerceSearch.ActionInput>{input});

for (SteakValueCommerceSearch.ProductOption opt : results[0].productOptions) {
    System.debug('PRODUCT: ' + opt.name);
    System.debug('URL: ' + opt.productUrl);
    System.debug('IMAGE: ' + opt.imageUrl);
}

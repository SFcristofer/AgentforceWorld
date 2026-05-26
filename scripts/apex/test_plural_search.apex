String searchTerm = 'parrillas';
SteakValueCommerceSearch.ActionInput input = new SteakValueCommerceSearch.ActionInput();
input.searchTerm = searchTerm;
List<SteakValueCommerceSearch.ActionResult> results = SteakValueCommerceSearch.search(new List<SteakValueCommerceSearch.ActionInput>{input});

System.debug('Search Term: ' + searchTerm);
for (SteakValueCommerceSearch.ProductOption opt : results[0].productOptions) {
    System.debug('MATCH: ' + opt.name);
}

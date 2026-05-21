Id mediaId = '20YWD0000052ZGX2A2';
SObject mc = Database.query('SELECT Id, ContentKey FROM ManagedContent WHERE Id = \'' + mediaId + '\'');
System.debug('CONTENT_KEY: ' + mc.get('ContentKey'));

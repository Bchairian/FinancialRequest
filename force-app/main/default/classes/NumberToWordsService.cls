public class NumberToWordsService {
    public class RequestPayload {
        public Decimal value;
        public String languageCode;
        public String dialect;
        public String currencyCode;
        public Map<String, String> options;
    }

    public class ResponsePayload {
        public String message;
    }

    public static HttpResponse convertNumberToWords(Decimal amount) {
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        String apiKey ='';
        if(!Test.isRunningTest()){
            Saika_Setting__c settings = Saika_Setting__c.getOrgDefaults();
            apiKey = settings.Key__c;
        }
        
        request.setEndpoint('https://number2words4.p.rapidapi.com/api');
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setHeader('X-RapidAPI-Key', apiKey); // 
        request.setTimeout(10000);

        /*RequestPayload payload = new RequestPayload();
        payload.value = amount;
        payload.languageCode = 'de';     // For German words
        payload.dialect = 'DE';          // Germany dialect
        payload.currencyCode = 'EUR';    // Optional: relevant if you want currency included
        payload.options = new Map<String, String>{
            'formatStyle' => 'standard'
        };
        
        request.setBody(JSON.serialize(payload));
        HttpResponse response;
        if(!Test.isRunningTest()){
          response = http.send(request);
          return response;
        }
        else{
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://example.com/example/test');
            req.setMethod('GET');
            Http h = new Http();
            HttpResponse res = h.send(req);
            return res;
        }*/
        RequestPayload payload = new RequestPayload();
        payload.value = amount;
        payload.languageCode = 'de';
        payload.dialect = 'DE';
        payload.currencyCode = 'EUR';
        payload.options = new Map<String, String>{ 'formatStyle' => 'standard' };

        request.setBody(JSON.serialize(payload));

        Integer maxRetries = 3;
        Integer attempt = 0;
        HttpResponse response;

        while (attempt < maxRetries) {
            attempt++;
            try {
                if (!Test.isRunningTest()) {
                    response = http.send(request);
                } else {
                    HttpRequest req = new HttpRequest();
                    req.setEndpoint('https://example.com/example/test');
                    req.setMethod('GET');
                    Http h = new Http();
                    response = h.send(req);
                }

                // Success or non-401 error, return immediately
                if (response.getStatusCode() != 401) {
                    return response;
                }

            } catch (Exception ex) {
                // Optionally log error or count towards retry
                System.debug('HTTP callout failed on attempt ' + attempt + ': ' + ex.getMessage());
            }
        }

        // If all retries failed with 401, return last response (could be null)
        return response;
        
    }
}
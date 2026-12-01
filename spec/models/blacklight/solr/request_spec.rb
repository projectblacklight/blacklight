# frozen_string_literal: true

RSpec.describe Blacklight::Solr::Request, :api do
  subject(:solr_request) { described_class.new }

  context 'with some solr parameter keys' do
    before do
      solr_request[:qt] = 'hey'
      solr_request[:fq] = ["what's up.", "dood"]
      solr_request['q'] = "what's"
      solr_request[:wt] = "going"
      solr_request[:start] = "on"
      solr_request[:rows] = "Man"
      solr_request['hl'] = "I"
      solr_request['hl.fl'] = "wish"
      solr_request['group'] = "I"
      solr_request['defType'] = "had"
      solr_request['spellcheck'] = "a"
      solr_request['spellcheck.q'] = "fleece"
      solr_request['f.title_facet.facet.limit'] = "vest"
    end

    it "accepts valid parameters" do
      expect(solr_request.to_hash).to eq("defType" => "had",
                                         "f.title_facet.facet.limit" => "vest",
                                         "fq" => ["what's up.", "dood"],
                                         "group" => "I",
                                         "hl" => "I",
                                         "hl.fl" => "wish",
                                         "q" => "what's",
                                         "qt" => "hey",
                                         "rows" => "Man",
                                         "spellcheck" => "a",
                                         "spellcheck.q" => "fleece",
                                         "start" => "on",
                                         "wt" => "going")
    end
  end

  describe '#append_query' do
    it 'populates the q parameter' do
      solr_request.append_query 'this is my query'
      expect(solr_request['q']).to eq 'this is my query'
    end

    it 'handles multiple queries by converting it to a boolean query' do
      solr_request.append_query 'this is my query'
      solr_request.append_query 'another:query'
      expect(solr_request).not_to have_key 'q'
      expect(solr_request.dig('json', 'query', 'bool', 'must')).to contain_exactly('this is my query', 'another:query')
    end
  end

  describe '#append_boolean_query' do
    it 'populates the boolean query with the queries' do
      solr_request.append_boolean_query :must, 'required'
      solr_request.append_boolean_query :should, 'optional'
      solr_request.append_boolean_query :should, 'also optional'

      expect(solr_request.dig('json', 'query', 'bool')).to include should: ['optional', 'also optional'], must: ['required']
    end

    it 'converts existing q parameters to a boolean query' do
      solr_request['q'] = 'some query'
      solr_request.append_boolean_query :must, 'also required'

      expect(solr_request.dig('json', 'query', 'bool', 'must')).to contain_exactly('some query', 'also required')
    end

    it 'filters out empty query' do
      solr_request['q'] = ""
      solr_request.append_boolean_query :must, 'present query'

      expect(solr_request.dig('json', 'query', 'bool', 'must')).to contain_exactly('present query')
    end
  end
end

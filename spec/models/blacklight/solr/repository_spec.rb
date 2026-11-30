# frozen_string_literal: true

RSpec.describe Blacklight::Solr::Repository, :api do
  subject(:repository) do
    described_class.new blacklight_config
  end

  let :blacklight_config do
    CatalogController.blacklight_config.deep_copy
  end

  let(:all_docs_query) { '' }

  let :mock_response do
    { response: { docs: [document] } }
  end

  let :document do
    {}
  end

  describe "#find" do
    it "uses the document-specific solr path" do
      blacklight_config.document_solr_path = 'abc'
      blacklight_config.solr_path = 'xyz'
      allow(repository.connection).to receive(:send_and_receive).with('abc', anything).and_return(mock_response)
      expect(repository.find("123")).to be_a Blacklight::Solr::Response
    end

    it "uses a default :qt param" do
      allow(repository.connection).to receive(:send_and_receive).with('get', hash_including(params: hash_including(ids: '123'))).and_return(mock_response)
      expect(repository.find("123", {})).to be_a Blacklight::Solr::Response
    end

    context "without a document solr path configured" do
      before do
        blacklight_config.document_solr_path = nil
      end

      it "uses the default solr path" do
        blacklight_config.solr_path = 'xyz'
        allow(repository.connection).to receive(:send_and_receive).with('xyz', anything).and_return(mock_response)
        expect(repository.find("123")).to be_a Blacklight::Solr::Response
      end
    end

    it "preserves the class of the incoming params" do
      doc_params = ActiveSupport::HashWithIndifferentAccess.new
      allow(repository.connection).to receive(:send_and_receive).with('get', anything).and_return(mock_response)
      response = repository.find("123", doc_params)
      expect(response).to be_a Blacklight::Solr::Response
      expect(response.params).to be_a ActiveSupport::HashWithIndifferentAccess
    end
  end

  describe '#find_many' do
    context 'with a configured fetch_many_documents_path' do
      it 'uses the path' do
        blacklight_config.fetch_many_documents_path = 'documents'
        allow(repository.connection).to receive(:send_and_receive).with('documents', anything).and_return(mock_response)
        expect(repository.find_many({})).to be_a Blacklight::Solr::Response
      end
    end

    context 'without a configured fetch_many_documents_path' do
      it 'falls back to the search path' do
        blacklight_config.solr_path = 'xyz'
        allow(repository.connection).to receive(:send_and_receive).with('xyz', anything).and_return(mock_response)
        expect(repository.find_many({})).to be_a Blacklight::Solr::Response
      end
    end
  end

  describe "#search" do
    context 'with positional params' do
      it "uses the search-specific solr path" do
        blacklight_config.solr_path = 'xyz'
        allow(repository.connection).to receive(:send_and_receive).with('xyz', anything).and_return(mock_response)
        allow(Blacklight.deprecation).to receive(:warn)
        expect(repository.search({})).to be_a Blacklight::Solr::Response
      end
    end

    it "uses the search-specific solr path" do
      blacklight_config.solr_path = 'xyz'
      allow(repository.connection).to receive(:send_and_receive).with('xyz', anything).and_return(mock_response)
      expect(repository.search(params: {})).to be_a Blacklight::Solr::Response
    end

    it "can be called with no args" do
      blacklight_config.solr_path = 'xyz'
      allow(repository.connection).to receive(:send_and_receive).with('xyz', anything).and_return(mock_response)
      expect(repository.search).to be_a Blacklight::Solr::Response
    end

    it "uses the default solr path" do
      allow(repository.connection).to receive(:send_and_receive).with('select', anything).and_return(mock_response)
      expect(repository.search(params: {})).to be_a Blacklight::Solr::Response
    end

    it "uses a default :qt param" do
      blacklight_config.qt = 'xyz'
      allow(repository.connection).to receive(:send_and_receive).with('select', hash_including(params: { qt: 'xyz' })).and_return(mock_response)
      expect(repository.search(params: {})).to be_a Blacklight::Solr::Response
    end

    it "uses the provided :qt param" do
      blacklight_config.qt = 'xyz'
      allow(repository.connection).to receive(:send_and_receive).with('select', hash_including(params: { qt: 'abc' })).and_return(mock_response)
      expect(repository.search(params: { qt: 'abc' })).to be_a Blacklight::Solr::Response
    end

    it "preserves the class of the incoming params" do
      search_params = ActiveSupport::HashWithIndifferentAccess.new
      search_params[:q] = "query"
      allow(repository.connection).to receive(:send_and_receive).with('select', anything).and_return(mock_response)

      response = repository.search(params: search_params)
      expect(response).to be_a Blacklight::Solr::Response
      expect(response.params).to be_a ActiveSupport::HashWithIndifferentAccess
    end

    it "calls send_and_receive with params returned from request factory method" do
      expect(blacklight_config.http_method).to eq :get
      input_params = { q: all_docs_query }
      allow(repository.connection).to receive(:send_and_receive) do |path, params|
        expect(path).to eq 'select'
        expect(params[:method]).to eq :get
        expect(params[:params]).to include input_params
      end.and_return('response' => { 'docs' => [] })
      repository.search(params: input_params)
    end

    it "raises a Blacklight exception if RSolr can't connect to the Solr instance" do
      allow(repository.connection).to receive(:send_and_receive).and_raise(Errno::ECONNREFUSED)
      expect { repository.search(params: {}) }.to raise_exception(/Unable to connect to Solr instance/)
    end

    it "raises a Blacklight exception if RSolr raises a timeout error connecting to Solr instance" do
      rsolr_timeout = RSolr::Error::Timeout.new(nil, nil)
      allow(rsolr_timeout).to receive(:to_s).and_return("mocked RSolr timeout")

      allow(repository.connection).to receive(:send_and_receive).and_raise(rsolr_timeout)
      expect { repository.search(params: {}) }.to raise_exception(Blacklight::Exceptions::RepositoryTimeout, /Timeout connecting to Solr instance/)
    end

    it "instruments the request with ActiveSupport::Notifications" do
      allow(repository.connection).to receive(:send_and_receive).and_return(mock_response)

      payload = nil
      callback = ->(event) { payload = event.payload }
      ActiveSupport::Notifications.subscribed(callback, "solr_request.blacklight") do
        repository.search(params: {})
      end

      expect(payload).to include(path: 'select', method: :get)
    end

    it "instruments a json query dsl request as post, regardless of http_method configuration" do
      blacklight_config.http_method = :get
      allow(repository.connection).to receive(:send_and_receive).and_return(mock_response)

      payload = nil
      callback = ->(event) { payload = event.payload }
      ActiveSupport::Notifications.subscribed(callback, "solr_request.blacklight") do
        repository.search(params: { json: { query: 'foo' } })
      end

      expect(payload).to include(method: :post)
    end
  end

  describe "#build_solr_request" do
    let(:input_params) { { q: all_docs_query } }
    let(:actual_params) { subject.build_solr_request(input_params) }

    describe "http_method configuration" do
      describe "using default" do
        it "defaults to get" do
          expect(blacklight_config.http_method).to eq :get
          expect(actual_params[:method]).to eq :get
          expect(actual_params[:params]).to include input_params
          expect(actual_params).not_to have_key :data
        end
      end

      describe "setting to post" do
        let(:blacklight_config) do
          config = Blacklight::Configuration.new
          config.http_method = :post
          config
        end

        it "keep value set to post" do
          expect(blacklight_config.http_method).to eq :post
          expect(actual_params[:method]).to eq :post
          expect(actual_params[:data]).to include input_params
          expect(actual_params).not_to have_key :params
        end
      end
    end

    context 'with json parameters' do
      let(:input_params) { { json: { query: { bool: {} } } } }

      it 'sends a post request with some json' do
        expect(actual_params[:method]).to eq :post
        expect(JSON.parse(actual_params[:data]).with_indifferent_access).to include(query: { bool: {} })
        expect(actual_params[:headers]).to include({ 'Content-Type' => 'application/json' })
      end

      context "without a json solr path configured" do
        before do
          blacklight_config.json_solr_path = nil
        end

        it "uses the default solr path" do
          blacklight_config.solr_path = 'xyz'
          allow(repository.connection).to receive(:send_and_receive) do |path|
            expect(path).to eq 'xyz'
          end
          repository.search(params: input_params)
        end
      end

      context "with a json solr path configured" do
        before do
          blacklight_config.json_solr_path = 'my-great-json'
        end

        it "uses the configured json_solr_path" do
          allow(repository.connection).to receive(:send_and_receive) do |path|
            expect(path).to eq 'my-great-json'
          end
          repository.search(params: input_params)
        end
      end
    end
  end

  describe "http_method configuration", :integration do
    let(:blacklight_config) do
      config = Blacklight::Configuration.new
      config.http_method = :post
      config
    end

    it "sends a post request to solr and get a response back" do
      response = repository.search(params: { q: all_docs_query })
      expect(response.docs.length).to be >= 1
    end
  end

  describe '#ping' do
    subject { repository.ping }

    it { is_expected.to be true }

    it "instruments the request with ActiveSupport::Notifications" do
      payload = nil
      callback = ->(event) { payload = event.payload }
      ActiveSupport::Notifications.subscribed(callback, "solr_request.blacklight") do
        repository.ping
      end

      expect(payload).to include(path: 'admin/ping', method: :get)
    end
  end

  describe "debug logging" do
    let(:io) { StringIO.new }
    let(:test_logger) { Logger.new(io, level: Logger::DEBUG) }

    before do
      allow(Blacklight).to receive(:logger).and_return(test_logger)
      allow(repository.connection).to receive(:send_and_receive).and_return(mock_response)
    end

    it "logs the solr query at debug, never at info" do
      repository.search(params: { q: 'test' })

      expect(io.string).to include("test")
      expect(io.string).not_to include("INFO")
    end

    it "does not log the full response by default" do
      repository.search(params: { q: 'test' })

      expect(io.string).not_to include("Solr response")
    end

    context "when BLACKLIGHT_VERBOSE_LOGGING is set" do
      before { stub_const('BLACKLIGHT_VERBOSE_LOGGING', true) }

      it "logs the full response at debug, never at info" do
        repository.search(params: { q: 'test' })

        expect(io.string).to include("Solr response")
        expect(io.string).not_to include("INFO")
      end
    end
  end
end

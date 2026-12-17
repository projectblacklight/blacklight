# frozen_string_literal: true

module Blacklight::Solr
  class Repository < Blacklight::AbstractRepository
    ##
    # Find a single solr document result (by id) using the document configuration
    # @param [String] id document's unique key value
    # @param [Hash] params additional solr query parameters
    def find id, params = {}
      doc_params = SingleDocSearchBuilder.new(self, id, params)

      solr_response = send_and_receive blacklight_config.document_solr_path || blacklight_config.solr_path, doc_params
      raise Blacklight::Exceptions::RecordNotFound if solr_response.documents.empty?

      solr_response
    end

    # Find multiple documents by their ids
    # @param [Hash] _params query parameters
    def find_many(params)
      search(params: params, path: blacklight_config.fetch_many_documents_path)
    end

    ##
    # Execute a search query against solr
    # @param [Hash,Blacklight::SearchBuilder] params solr query parameters
    # @param [String] path solr request handler path
    def search pos_params = nil, path: nil, params: nil, **kwargs
      Blacklight.deprecation.warn("Passing positional arguments to search() is deprecated. Use the params kwarg instead.") if pos_params

      request_params = (params || pos_params || {}).reverse_merge(kwargs).reverse_merge({ qt: blacklight_config.qt })

      send_and_receive(path || default_search_path(request_params), request_params)
    end

    # @param [Hash] request_params
    # @return [Blacklight::Suggest::Response]
    def suggestions(request_params)
      instrument_solr_request(suggest_handler_path, request_params) do
        suggest_results = connection.send_and_receive(suggest_handler_path, params: request_params)
        Blacklight::Suggest::Response.new suggest_results, request_params, suggest_handler_path, suggester_name
      end
    end

    ##
    # Gets a list of available fields
    # @return [Hash]
    def reflect_fields
      doc_params = FieldReflectionSearchBuilder.new(self)
      send_and_receive('admin/luke', doc_params)['fields']
    end

    ##
    # @return [boolean] true if the repository is reachable
    def ping?
      response = instrument_solr_request('admin/ping', {}) { connection.send_and_receive('admin/ping', {}) }
      Blacklight.logger&.info("Ping [#{connection.uri}] returned: '#{response['status']}'")
      response['status'] == "OK"
    end

    alias ping ping?
    Blacklight.deprecation.deprecate_methods(Repository, ping: 'use Repository#ping? instead')

    ##
    # Execute a solr query at the given path with the parameters
    # TODO: Make this private after we have a way to abstract admin/luke and ping
    # @see [RSolr::Client#send_and_receive]
    # @param [String] path solr path (defaults to blacklight_config.solr_path)
    # @param [Hash, Blacklight::SearchBuilder] solr_params parameters for RSolr::Client#send_and_receive
    # @return [Blacklight::Solr::Response] the solr response object
    # rubocop:disable Metrics/AbcSize
    def send_and_receive(path, solr_params = {})
      request = build_solr_request(solr_params)
      instrument_solr_request(path, solr_params, method: request[:method]) do
        res = connection.send_and_receive(path, request)
        blacklight_config.response_model.new(res, solr_params, document_model: blacklight_config.document_model, blacklight_config: blacklight_config)
      end
    rescue *defined_rsolr_timeout_exceptions => e
      raise Blacklight::Exceptions::RepositoryTimeout, "Timeout connecting to Solr instance using #{connection.inspect}: #{e.inspect}"
    rescue Errno::ECONNREFUSED => e
      # intended for and likely to be a RSolr::Error:ConnectionRefused, specifically.
      raise Blacklight::Exceptions::ECONNREFUSED, "Unable to connect to Solr instance using #{connection.inspect}: #{e.inspect}"
    rescue RSolr::Error::Http => e
      raise Blacklight::Exceptions::InvalidRequest, e.message
    end
    # rubocop:enable Metrics/AbcSize

    # @return [Hash]
    # @!visibility private
    def build_solr_request(solr_params)
      if uses_json_query_dsl?(solr_params)
        {
          data: { params: solr_params.to_hash.except(:json) }.merge(solr_params[:json]).to_json,
          method: :post,
          headers: { 'Content-Type' => 'application/json' }
        }
      else
        key = blacklight_config.http_method == :post ? :data : :params
        {
          key => solr_params.to_hash,
          method: blacklight_config.http_method
        }
      end
    end

    private

    def instrument_solr_request(path, params, method: :get)
      ActiveSupport::Notifications.instrument("solr_request.blacklight", path: path, params: params, method: method) do |payload|
        payload[:response] = yield
      end
    end

    ##
    # @return [String]
    def suggest_handler_path
      blacklight_config.autocomplete_path
    end

    def suggester_name
      blacklight_config.autocomplete_suggester
    end

    def build_connection
      RSolr.connect(connection_config.merge(adapter: connection_config[:http_adapter]))
    end

    # RSolr 2.4.0+ has a RSolr::Error::Timeout that we'd like to treat specially
    # instead of lumping into RSolr::Error::Http. Before that we can not rescue
    # specially, so return an empty array.
    #
    # @return [Array<Exception>] that can be used, with a splat, as argument
    #   to a ruby rescue
    def defined_rsolr_timeout_exceptions
      if defined?(RSolr::Error::Timeout)
        [RSolr::Error::Timeout]
      else
        []
      end
    end

    # @return [String]
    def default_search_path(solr_params)
      return blacklight_config.json_solr_path if blacklight_config.json_solr_path && uses_json_query_dsl?(solr_params)

      blacklight_config.solr_path
    end

    # @return [Boolean]
    def uses_json_query_dsl?(solr_params)
      solr_params[:json].present?
    end
  end
end

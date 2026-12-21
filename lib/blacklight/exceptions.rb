# frozen_string_literal: true

module Blacklight
  module Exceptions
    class AccessDenied < StandardError
    end

    class RecordNotFound < RuntimeError
    end

    class InvalidRequest < StandardError
    end

    # Raised when the requested page is beyond what the search backend can serve
    class PageOutOfRange < InvalidRequest
    end

    class ExpiredSessionToken < StandardError
    end

    class ECONNREFUSED < ::Errno::ECONNREFUSED; end

    class RepositoryTimeout < Timeout::Error; end

    class IconNotFound < StandardError
    end
  end
end

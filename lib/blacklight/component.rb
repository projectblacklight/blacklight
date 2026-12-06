# frozen_string_literal: true

require 'view_component/version'

module Blacklight
  class Component < ViewComponent::Base
    class << self
      alias upstream_sidecar_files sidecar_files

      # Instantiate +component_class+, passing +document+ as a `document:` keyword
      # argument only when its initializer accepts one. This lets applications
      # that configure custom components with older initializer signatures keep
      # working while we transition to passing the document explicitly.
      # @api private
      # @todo Remove in Blacklight 10 and always pass `document:`
      def new_with_document(component_class, document, **)
        return component_class.new(document:, **) if accepts_document_keyword?(component_class)

        warn_document_keyword_deprecation(component_class)
        component_class.new(**)
      end

      def reset_compiler!
        @__vc_compiler = nil
      end

      # This allows the host application to provide erb templates that override the templates
      # provided by Blacklight.
      def sidecar_files(*args, **kwargs)
        upstream_sidecar_files(*args, **kwargs).map do |path|
          components_path = config.generate.path

          app_path = Rails.root.join(path.slice(path.index(components_path)..-1).to_s).to_s

          if File.exist?(app_path)
            app_path
          else
            path
          end
        end
      end

      private

      def accepts_document_keyword?(component_class)
        component_class.instance_method(:initialize).parameters.any? do |type, name|
          type == :keyrest || ([:key, :keyreq].include?(type) && name == :document)
        end
      end

      def warn_document_keyword_deprecation(component_class)
        @warned_document_keyword_classes ||= Set.new
        return unless @warned_document_keyword_classes.add?(component_class)

        Blacklight.deprecation.warn("#{component_class}#initialize should accept a `document:` keyword argument. " \
                                    "Blacklight 10 will always pass it.")
      end
    end

    private

    # Set @document without clobbering a value a subclass assigned before calling super.
    # @api private
    # @todo In Blacklight 10, replace calls with a plain `@document = document`
    def assign_document(document)
      if instance_variable_defined?(:@document)
        Blacklight.deprecation.warn("#{self.class.name} assigns @document before calling super. " \
                                    "Blacklight 10 will overwrite it with the `document:` argument; " \
                                    "pass the document to super instead.")
      end

      @document = document if document
    end
  end
end

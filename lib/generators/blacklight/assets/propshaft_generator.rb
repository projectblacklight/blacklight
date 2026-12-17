# frozen_string_literal: true

module Blacklight
  module Assets
    class PropshaftGenerator < Rails::Generators::Base
      def add_package
        if ENV['CI']
          run "yarn add file:#{Blacklight::Engine.root}"
        else
          run "yarn add blacklight-frontend@#{Blacklight::VERSION}"
        end
      end

      def add_third_party_packages
        run 'yarn add @github/auto-complete-element'
      end

      # Bootstrap 5 does not compile with Dart Sass 2
      def pin_sass
        run 'yarn add sass@^1'
      end

      def add_package_assets
        append_to_file 'app/assets/stylesheets/application.bootstrap.scss' do
          <<~CONTENT
            @import url("blacklight.css");
          CONTENT
        end

        append_to_file 'app/javascript/application.js' do
          <<~CONTENT
            import Blacklight from "blacklight-frontend";
            import githubAutoCompleteElement from "@github/auto-complete-element";
          CONTENT
        end
      end
    end
  end
end

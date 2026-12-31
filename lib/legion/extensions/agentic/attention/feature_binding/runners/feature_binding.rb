# frozen_string_literal: true

require 'legion/logging'

module Legion
  module Extensions
    module Agentic
      module Attention
        module FeatureBinding
          module Runners
            module FeatureBinding
              include Legion::Logging::Helper
              include Legion::Extensions::Helpers::Lex if Legion::Extensions.const_defined?(:Helpers, false) &&
                                                          Legion::Extensions::Helpers.const_defined?(:Lex, false)

              def register_feature(id:, dimension:, value:, source: :perception, salience: 0.5, **)
                feature = field.register_feature(id: id, dimension: dimension, value: value, source: source,
                                                 salience: salience)
                if feature
                  log.debug { "action=register_feature features=#{field.feature_count}" }
                  { success: true, feature: feature.to_h, total_features: field.feature_count }
                else
                  log.warn { 'action=register_feature status=skipped reason=limit_reached' }
                  { success: false, reason: :limit_reached }
                end
              end

              def bind_features(feature_ids:, attention: false, **)
                obj = field.bind(feature_ids: feature_ids, attention: attention)
                if obj
                  log.debug { "action=bind_features objects=#{field.object_count}" }
                  { success: true, object: obj.to_h, total_objects: field.object_count }
                else
                  log.debug { 'action=bind_features status=skipped reason=insufficient_features' }
                  { success: false, reason: :insufficient_features }
                end
              end

              def attend_object(object_id:, **)
                obj = field.attend(object_id: object_id.to_sym)
                if obj
                  log.debug { 'action=attend_object status=attended' }
                  { success: true, object: obj.to_h }
                else
                  log.debug { 'action=attend_object status=skipped reason=not_found' }
                  { success: false, reason: :not_found }
                end
              end

              def unbind_object(object_id:, **)
                removed = field.unbind(object_id: object_id.to_sym)
                log.debug { "action=unbind_object removed=#{removed}" }
                { success: removed }
              end

              def features_of_object(object_id:, **)
                features = field.features_of(object_id: object_id.to_sym)
                log.debug { "action=features_of_object count=#{features.size}" }
                { success: true, features: features, count: features.size }
              end

              def objects_with(feature_id:, **)
                objects = field.objects_with_feature(feature_id: feature_id)
                log.debug { "action=objects_with count=#{objects.size}" }
                { success: true, objects: objects, count: objects.size }
              end

              def illusory_conjunctions(**)
                illusions = field.illusory_conjunctions
                log.debug { "action=illusory_conjunctions count=#{illusions.size}" }
                { success: true, illusory: illusions, count: illusions.size }
              end

              def unbound_features(**)
                unbound = field.unbound_features
                log.debug { "action=unbound_features count=#{unbound.size}" }
                { success: true, unbound: unbound, count: unbound.size }
              end

              def search_features(dimension:, value: nil, **)
                results = field.search_by_dimension(dimension: dimension, value: value)
                log.debug { "action=search_features count=#{results.size}" }
                { success: true, results: results, count: results.size }
              end

              def update_feature_binding(**)
                before = field.feature_count + field.object_count
                field.decay_all
                log.debug { "action=update_feature_binding features=#{field.feature_count} objects=#{field.object_count}" } if before.positive?
                { success: true, features: field.feature_count, objects: field.object_count }
              end

              def feature_binding_stats(**)
                stats = field.to_h
                log.debug { "action=feature_binding_stats features=#{stats[:features]} objects=#{stats[:objects]}" }
                { success: true, stats: stats }
              end

              private

              def field
                @field ||= Legion::Extensions::Agentic::Attention::FeatureBinding::Helpers::BindingField.new
              end
            end
          end
        end
      end
    end
  end
end

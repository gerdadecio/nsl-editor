# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#
#   This file is part of the NSL Editor.
#
#   Licensed under the Apache License, Version 2.0 (the "License");
#   you may not use this file except in compliance with the License.
#   You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
#   Unless required by applicable law or agreed to in writing, software
#   distributed under the License is distributed on an "AS IS" BASIS,
#   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#   See the License for the specific language governing permissions and
#   limitations under the License.

# Rails class for the Name Category table.
# == Schema Information
#
# Table name: name_category
#
#  id                            :bigint           not null, primary key
#  description_html              :text
#  enabled                       :boolean          default(TRUE), not null
#  lock_version                  :bigint           default(0), not null
#  max_parents_allowed           :integer          default(0), not null
#  min_parents_required          :integer          default(0), not null
#  name                          :string(50)       not null
#  parent_1_help_text            :text
#  parent_2_help_text            :text
#  requires_family               :boolean          default(FALSE), not null
#  requires_higher_ranked_parent :boolean          default(FALSE), not null
#  requires_name_element         :boolean          default(FALSE), not null
#  sort_order                    :integer          default(0), not null
#  takes_author_only             :boolean          default(FALSE), not null
#  takes_authors                 :boolean          default(FALSE), not null
#  takes_cultivar_scoped_parent  :boolean          default(FALSE), not null
#  takes_hybrid_scoped_parent    :boolean          default(FALSE), not null
#  takes_name_element            :boolean          default(FALSE), not null
#  takes_rank                    :boolean          default(FALSE), not null
#  takes_verbatim_rank           :boolean          default(FALSE), not null
#  rdf_id                        :string(50)
#
# Indexes
#
#  name_category_rdfid           (rdf_id)
#  uk_rxqxoenedjdjyd4x7c98s59io  (name) UNIQUE
#
class NameCategory < ApplicationRecord
  self.table_name = "name_category"
  self.primary_key = "id"
  self.sequence_name = "nsl_global_seq"
  # Category codes, matched against code (rdf_id, or name as a slug).
  SCIENTIFIC_CATEGORY = "scientific"
  SCIENTIFIC_HYBRID_FORMULA_CATEGORY = "scientific-hybrid-formula"
  SCIENTIFIC_HYBRID_FORMULA_UNKNOWN_2ND_PARENT_CATEGORY =
    "scientific-hybrid-formula-unknown-2nd-parent"
  PHRASE_NAME = "phrase-name"
  NAMED_HYBRID = "named-hybrid"
  CULTIVAR_CATEGORY = "cultivar"
  CULTIVAR_HYBRID_CATEGORY = "cultivar-hybrid"
  NAMED_HYBRID_CATEGORY = "named-hybrid"
  OTHER_CATEGORY = "other"
  CODES = [
    SCIENTIFIC_CATEGORY, SCIENTIFIC_HYBRID_FORMULA_CATEGORY,
    SCIENTIFIC_HYBRID_FORMULA_UNKNOWN_2ND_PARENT_CATEGORY, PHRASE_NAME,
    NAMED_HYBRID_CATEGORY, CULTIVAR_CATEGORY, CULTIVAR_HYBRID_CATEGORY,
    OTHER_CATEGORY
  ].freeze

  has_many :name_types

  # Categories this dataset offers for new names (NSL-6078). Until a
  # dataset's database has the enabled column, every category counts as
  # enabled, so the Editor can be released before the schema change.
  def self.enabled
    column_names.include?("enabled") ? where(enabled: true) : all
  end

  # A category's stable code (NSL-6078). name is a display label that can
  # differ between datasets ("Scientific name"); rdf_id holds the code
  # ("scientific"). When rdf_id is blank or not one of CODES (a dataset that
  # has not filled it in, or holds some other identifier there), the code
  # falls back to name as a slug: "scientific hybrid formula" gives
  # "scientific-hybrid-formula".
  def self.code_for(rdf_id, name)
    code = rdf_id.to_s.strip.downcase
    return code if CODES.include?(code)

    name.to_s.strip.downcase.tr(" ", "-")
  end

  # Matches the way code_for builds a code: rdf_id first, then name as a
  # slug, both ignoring case and surrounding spaces.
  def self.find_by_code(code)
    return if code.blank?

    code = code.to_s.strip.downcase
    find_by("lower(trim(rdf_id)) = ?", code) ||
      find_by("lower(trim(name)) = ?", code.tr("-", " "))
  end

  def self.enabled_codes
    enabled.pluck(:rdf_id, :name).map { |rdf_id, name| code_for(rdf_id, name) }
  end

  def self.phrase_name
    find_by_code(PHRASE_NAME)
  end

  def code
    self.class.code_for(rdf_id, name)
  end

  def needs_top_buttons?
    scientific?
  end

  def scientific?
    code == SCIENTIFIC_CATEGORY
  end

  def scientific_hybrid_formula?
    code == SCIENTIFIC_HYBRID_FORMULA_CATEGORY
  end

  def scientific_hybrid_formula_unknown_2nd_parent?
    code == SCIENTIFIC_HYBRID_FORMULA_UNKNOWN_2ND_PARENT_CATEGORY
  end

  def cultivar?
    code == CULTIVAR_CATEGORY
  end

  def cultivar_hybrid?
    code == CULTIVAR_HYBRID_CATEGORY
  end

  def phrase_name?
    code == PHRASE_NAME
  end

  def named_hybrid?
    code == NAMED_HYBRID
  end

  def other?
    code == OTHER_CATEGORY
  end

  # count the types?
  def only_one_type?
    name_types.size == 1
  end

  def takes_rank?
    takes_rank
  rescue StandardError
    # transitional code
    Rails.logger.error("Falling back to static takes_rank criteria because name_category.takes_rank was not found")
    scientific? ||
      scientific_hybrid_formula? ||
      cultivar? ||
      cultivar_hybrid? ||
      phrase_name?
  end

  def takes_authors?
    takes_authors
  end

  def takes_author_only?
    takes_author_only
  end

  def takes_name_element?
    takes_name_element
  end

  def requires_parent_1?
    min_parents_required > 0
  end

  def requires_parent_2?
    min_parents_required > 1
  end

  def requires_name_element?
    requires_name_element
  end

  def requires_higher_ranked_parent?
    requires_higher_ranked_parent
  end

  def takes_cultivar_scoped_parent?
    takes_cultivar_scoped_parent
  end

  def takes_hybrid_scoped_parent?
    takes_hybrid_scoped_parent
  end

  def takes_verbatim_rank?
    takes_verbatim_rank
  end

  def takes_parent_1?
    max_parents_allowed > 0
  end

  def takes_parent_2?
    max_parents_allowed > 1
  end
end

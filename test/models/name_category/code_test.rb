# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6078: categories are identified by code (rdf_id), not by name, which
# is a display label that differs between datasets.
class NameCategoryCodeTest < ActiveSupport::TestCase
  test "code is rdf_id when present" do
    category = name_categories(:scientific_hybrid_formula)
    assert_equal "Hybrid formula name", category.name
    assert_equal NameCategory::SCIENTIFIC_HYBRID_FORMULA_CATEGORY, category.code
  end

  test "code falls back to name as a slug when rdf_id is blank" do
    category = NameCategory.new(name: "scientific hybrid formula unknown 2nd parent", rdf_id: "")
    assert_equal NameCategory::SCIENTIFIC_HYBRID_FORMULA_UNKNOWN_2ND_PARENT_CATEGORY, category.code
  end

  test "code ignores case and spaces in rdf_id" do
    assert_equal NameCategory::SCIENTIFIC_CATEGORY,
                 NameCategory.new(name: "Scientific name", rdf_id: " Scientific ").code
  end

  test "code falls back to name when rdf_id is not a known code" do
    category = NameCategory.new(name: "cultivar hybrid", rdf_id: "http://example.org/legacy/42")
    assert_equal NameCategory::CULTIVAR_HYBRID_CATEGORY, category.code
  end

  test "predicates match on code" do
    assert name_categories(:scientific).scientific?
    assert name_categories(:cultivar_hybrid).cultivar_hybrid?
    assert name_categories(:phrase).phrase_name?
    assert name_categories(:named_hybrid).named_hybrid?
    assert_not name_categories(:cultivar_hybrid).cultivar?
  end

  test "find_by_code finds by rdf_id" do
    assert_equal name_categories(:phrase), NameCategory.find_by_code(NameCategory::PHRASE_NAME)
  end

  test "find_by_code falls back to name when no rdf_id matches" do
    name_categories(:phrase).update_columns(name: "phrase name", rdf_id: nil)
    assert_equal name_categories(:phrase), NameCategory.find_by_code(NameCategory::PHRASE_NAME)
  end

  test "find_by_code falls back to name ignoring case" do
    name_categories(:phrase).update_columns(name: "Phrase name", rdf_id: nil)
    assert_equal NameCategory::PHRASE_NAME, name_categories(:phrase).reload.code
    assert_equal name_categories(:phrase), NameCategory.find_by_code(NameCategory::PHRASE_NAME)
  end

  test "find_by_code falls back to name when rdf_id holds another identifier" do
    name_categories(:cultivar_hybrid).update_columns(name: "cultivar hybrid", rdf_id: "legacy-42")
    assert_equal name_categories(:cultivar_hybrid),
                 NameCategory.find_by_code(NameCategory::CULTIVAR_HYBRID_CATEGORY)
  end

  test "find_by_code returns nil for an unknown code" do
    assert_nil NameCategory.find_by_code("no-such-category")
  end

  test "find_by_code returns nil for a blank code" do
    name_categories(:phrase).update_columns(rdf_id: nil)
    assert_nil NameCategory.find_by_code(nil)
    assert_nil NameCategory.find_by_code("")
  end

  test "every constant is in CODES" do
    assert_equal 8, NameCategory::CODES.size
    assert_includes NameCategory::CODES, NameCategory::NAMED_HYBRID
  end

  test "enabled_codes lists the codes of enabled categories" do
    name_categories(:cultivar).update_columns(enabled: false)
    codes = NameCategory.enabled_codes
    assert_includes codes, NameCategory::SCIENTIFIC_CATEGORY
    assert_includes codes, NameCategory::CULTIVAR_HYBRID_CATEGORY
    assert_not_includes codes, NameCategory::CULTIVAR_CATEGORY
  end
end

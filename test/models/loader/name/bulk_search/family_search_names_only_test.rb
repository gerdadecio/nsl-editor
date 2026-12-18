# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6091: a family: bulk search matched on the family column alone, so it
# also returned in-batch notes placed with a family (simple name "N/A").
# Create draft instances then failed on them with
#   uncaught throw "Don't know how to handle loader_name <id>"
# The search now returns only name records, like simple-name searches.
class LoaderNameBulkSearchFamilySearchNamesOnlyTest < ActiveSupport::TestCase
  setup do
    @batch = loader_batch(:batch_one)
    @accepted = loader_names(:zzz_test_parent_no_match)
    @note = make_record("in-batch-note", rank: "none")
    @compiler_note = make_record("in-batch-compiler-note", rank: "none")
    @heading = make_record("heading", rank: "family", simple_name: "Myrtaceae", full_name: "Myrtaceae")
  end

  test "family search leaves out in-batch notes and headings" do
    ids = search("family: Myrtaceae").pluck(:id)

    assert_includes ids, @accepted.id
    assert_not_includes ids, @note.id
    assert_not_includes ids, @compiler_note.id
    assert_not_includes ids, @heading.id
  end

  test "family search with a list of families leaves out in-batch notes" do
    ids = search("family: Myrtaceae, Apiaceae").pluck(:id)

    assert_includes ids, @accepted.id
    assert_not_includes ids, @note.id
  end

  test "family search returns only name record types" do
    types = search("family: Myrtaceae").reorder(nil).distinct.pluck(:record_type)

    assert_empty types - Loader::Name::NAME_RECORD_TYPES
  end

  test "create draft instances no longer errors on a family-level note" do
    result = Loader::Batch::BulkController::CreateDraftInstanceJob.new(
      @batch.id, "family: Myrtaceae", "tester", 0
    ).run

    assert_nil result[:errors_reasons], "errors: #{result[:errors_reasons].inspect}"
  end

  private

  def search(string)
    Loader::Name::BulkSearch.new(string, @batch.id).search
  end

  def make_record(record_type, rank:, simple_name: nil, full_name: nil)
    Loader::Name.create!(
      loader_batch: @batch,
      record_type: record_type,
      family: "Myrtaceae",
      rank: rank,
      simple_name: simple_name,
      simple_name_as_loaded: simple_name || "N/A",
      full_name: full_name,
      seq: 0,
      created_by: "tester",
      updated_by: "tester",
    )
  end
end

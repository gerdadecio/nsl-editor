# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6091: Loader::Name::MakeOneInstance#create used to throw
#   "Don't know how to handle loader_name <id>"
# for a record that isn't a name, such as an in-batch note. It now declines
# it, so a bulk job logs a decline instead of an error.
class LoaderNameMakeOneInstanceRecordTypeNotProcessedTest < ActiveSupport::TestCase
  JOB_NUMBER = 999_999

  %w[in-batch-note in-batch-compiler-note].each do |record_type|
    test "declines an #{record_type} rather than throwing" do
      record = Loader::Name.create!(
        loader_batch: loader_batch(:batch_one),
        record_type: record_type,
        family: "Myrtaceae",
        rank: "none",
        simple_name_as_loaded: "N/A",
        seq: 0,
        created_by: "tester",
        updated_by: "tester",
      )

      result = Loader::Name::MakeOneInstance.new(record, "tester", JOB_NUMBER).create

      assert_equal({ declines: 1, declines_reasons: { record_type_not_processed: 1 } }, result)
    end
  end

  test "declines a record type it doesn't know rather than throwing" do
    record = loader_names(:zzz_test_parent_no_match)
    record.record_type = "something-new"

    result = Loader::Name::MakeOneInstance.new(record, "tester", JOB_NUMBER).create

    assert_equal({ declines: 1, declines_reasons: { record_type_not_processed: 1 } }, result)
  end
end

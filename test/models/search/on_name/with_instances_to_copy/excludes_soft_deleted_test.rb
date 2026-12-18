# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6072: the loader's copy-and-append list never offers a soft-deleted
# instance.
class SearchOnNameWithInstancesToCopyExcludesSoftDeletedTest < ActiveSupport::TestCase
  test "soft-deleted instances are not offered for copying" do
    name = names(:metrosideros_costata_gaertn)
    soft_deleted = instances(:a_soft_deleted_instance)
    assert soft_deleted.soft_deleted?, "fixture should be soft deleted"

    results = Search::OnName::WithInstancesToCopy.new([ name ]).names_with_instances
    offered_ids = results.grep(Instance).map(&:id)

    assert offered_ids.any?, "the name's live instances should still be offered"
    assert_not_includes offered_ids, soft_deleted.id
  end
end

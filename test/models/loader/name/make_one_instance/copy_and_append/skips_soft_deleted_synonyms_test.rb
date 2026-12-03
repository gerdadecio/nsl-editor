# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6072: copy-and-append never copies a soft-deleted synonym of the
# source instance.
class LoaderNameCopyAndAppendSkipsSoftDeletedSynonymsTest < ActiveSupport::TestCase
  setup do
    @loader_name = loader_names(:zzz_test_parent_with_match)
    @loader_name.loader_batch.update_columns(
      default_reference_id: references(:de_fructibus_et_seminibus_plantarum).id,
    )
    source = instances(:britten_created_angophora_costata)
    @match = loader_name_matches(:match_zzz_test_parent_with_match)
    @match.update_columns(name_id: source.name_id, source_for_copy_instance_id: source.id)
    # Leave the source with a single synonym, so its copy can't fail for an
    # unrelated reason such as a duplicate.
    instances(:metrosideros_costata_is_basionym_of_angophora_costata)
      .update_columns(cited_by_id: instances(:gaertner_created_metrosideros_costata).id)
    @synonym = instances(:xyz_costata_is_synonym_of_angophora_costata)
  end

  test "copies a live synonym" do
    assert_equal 1, copied_synonyms.size
  end

  test "does not copy a soft-deleted synonym" do
    @synonym.update_columns(deleted_at: Time.current)
    assert_empty copied_synonyms
  end

  private

  def copied_synonyms
    Loader::Name::MakeOneInstance::MakeOneStandaloneInstance::CopyAndAppend
      .new(@loader_name, "tester", 1).create
    new_standalone_id = @match.reload.standalone_instance_id
    assert new_standalone_id.present?, "a standalone instance should have been created"
    Instance.where(cited_by_id: new_standalone_id).to_a
  end
end

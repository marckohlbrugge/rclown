require "test_helper"

class StoragesControllerTest < ActionDispatch::IntegrationTest
  setup { @storage = storages(:source_bucket) }

  test "index lists the storages with how many backups use each" do
    get storages_url

    assert_response :success
    assert_select "li##{dom_id(@storage)}", /2 backups/
    assert_select "li##{dom_id(storages(:source_only_storage))}", /Unused/
  end

  test "show lists the backups that use the storage" do
    get storage_url(@storage)

    assert_select "li##{dom_id(backups(:daily_backup))}"
    assert_select "li##{dom_id(backups(:disabled_backup))}", count: 0
  end

  test "new and edit render the form" do
    get new_storage_url
    assert_select "form input[name='storage[bucket_name]']"

    get edit_storage_url(@storage)
    assert_select "form input[name='storage[bucket_name]'][value=?]", @storage.bucket_name
  end

  test "edit offers to delete only a storage no backup uses" do
    get edit_storage_url(@storage)
    assert_select "form[action=?] button", storage_path(@storage), text: "Delete storage", count: 0

    get edit_storage_url(storages(:source_only_storage))
    assert_select "button", "Delete storage"
  end
end

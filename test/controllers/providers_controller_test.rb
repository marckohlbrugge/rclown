require "test_helper"

class ProvidersControllerTest < ActionDispatch::IntegrationTest
  setup { @provider = providers(:amazon) }

  test "index lists the providers by name" do
    get providers_url

    assert_response :success
    assert_select "li.record a", "Amazon S3"
  end

  test "show lists the provider's storages and loads its other buckets lazily" do
    get provider_url(@provider)

    assert_select "a[href=?]", storage_path(storages(:shared_bucket))
    assert_select "turbo-frame[loading=lazy][src=?]", provider_buckets_path(@provider)
  end

  test "new renders the form" do
    get new_provider_url

    assert_select "form input[name='provider[provider_type]']", Provider::PROVIDER_TYPES.size
  end

  test "edit doesn't send the stored secret key to the browser" do
    get edit_provider_url(@provider)

    assert_response :success
    assert_not_includes response.body, @provider.secret_access_key
  end

  test "update with a blank secret key keeps the stored one" do
    assert_no_changes -> { @provider.reload.secret_access_key } do
      patch provider_url(@provider), params: { provider: { name: "Renamed", secret_access_key: "" } }
    end

    assert_equal "Renamed", @provider.reload.name
  end

  test "update replaces the secret key" do
    patch provider_url(@provider), params: { provider: { secret_access_key: "replacement" } }

    assert_equal "replacement", @provider.reload.secret_access_key
  end
end

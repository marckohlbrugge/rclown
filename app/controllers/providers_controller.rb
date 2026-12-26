class ProvidersController < ApplicationController
  before_action :set_provider, only: %i[show edit update destroy]

  def index
    @providers = Provider.includes(:storages).order(:name)
  end

  def show
  end

  def new
    @provider = Provider.new
  end

  def edit
  end

  def create
    @provider = Provider.new(provider_params)

    if @provider.save
      redirect_to @provider, notice: "Provider was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    @provider.assign_attributes(provider_params.except(:secret_access_key))
    @provider.secret_access_key = provider_params[:secret_access_key] unless keep_secret_key?

    if @provider.save
      redirect_to @provider, notice: "Provider was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @provider.destroy!
    redirect_to providers_path, notice: "Provider was successfully deleted.", status: :see_other
  end

  private
    def set_provider
      @provider = Provider.find(params[:id])
    end

    def provider_params
      params.require(:provider).permit(:name, :provider_type, :endpoint, :region, :access_key_id, :secret_access_key)
    end

    # B2 gets the key itself, not just a signature. Keeping it for another type or endpoint would let
    # anyone who can edit a provider have its key sent to their own server.
    def keep_secret_key?
      provider_params[:secret_access_key].blank? && !@provider.destination_changed?
    end
end

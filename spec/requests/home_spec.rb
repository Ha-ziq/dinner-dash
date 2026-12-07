require 'rails_helper'

RSpec.describe 'Home', type: :request do
  it 'returns a successful response' do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Dinner Dash')
  end
end

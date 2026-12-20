module Api
  class HealthController < ApplicationController
    def show
      response.headers["Cache-Control"] = "no-store"
      ApplicationRecord.connection_pool.with_connection do |connection|
        connection.select_value("SELECT 1")
      end

      render json: { api: "online", database: "connected" }
    rescue ActiveRecord::ConnectionNotEstablished, ActiveRecord::StatementInvalid
      render json: { api: "online", database: "unavailable" }, status: :service_unavailable
    end
  end
end

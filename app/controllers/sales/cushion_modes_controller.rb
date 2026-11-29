module Sales
  # «Modo colchón» (Fernando, 2026-11-29): each user turns it on or off for
  # Comercialización's Resumen (DecimalCushion).
  class CushionModesController < ApplicationController
    def update
      authorize [ :sales, :home ], :index?
      Current.user.update!(sales_cushion: params[:on] == "1")
      redirect_to sales_root_path
    end
  end
end

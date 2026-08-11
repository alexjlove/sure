class TreasuryPlansController < ApplicationController
  def show
    @treasury_plan = TreasuryPlan.new(Current.family).call
    @breadcrumbs = [ [ t("breadcrumbs.home"), root_path ], [ t("breadcrumbs.treasury_plan"), nil ] ]
  end
end

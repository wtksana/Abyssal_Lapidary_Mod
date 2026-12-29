-- The resource builder and the runtime share these item IDs and descriptions.
local drinks={
    {key="insight",id="AbyssalTea_Insight",
        zh={"茗百道·杨枝甘露","柚肉和西米沉在金色果浆里，像岩层里藏着的晶簇。\n\n矿物感知 · 今日可查看矿石成分，并为可刻面的原石预估最佳切法、售价和能力。"},
        en={"Mingbaidao · Mango Pomelo Sago","Pomelo and sago glint in golden mango like crystals in stone.\n\nMineral Sense · See what's inside ore today. Preview the best cut, price and effects for eligible stones."}},
    {key="purification",id="AbyssalTea_Purification",
        zh={"茗百道·伯牙绝弦","茉莉香在杯沿散开，晶石中那一丝不谐的颤音也随之止息。\n\n活化净化 · 今日完成刻面的活化宝石永久免除活化异常，保留活化率、正面能力和售价加成。"},
        en={"Mingbaidao · Boya Juexian","A hint of jasmine quiets the discordant note within the crystal.\n\nPurification · Quickened gems faceted today stay free of Quickening Anomalies. Their Quickening ratio, positive effects and price bonus remain intact."}},
    {key="polish",id="AbyssalTea_Polish",
        zh={"茗百道·芋泥麻薯牛乳茶","软糯麻薯裹着细密的芋泥，连最小的缝隙都被填满。\n\n宝石修复 · 今日标出表面损伤，抛光速度与半径翻倍，表面可修至 0%。修补脂注射速度翻倍，持续注射覆盖半径约翻倍，可深入修复。脂罐品质下限不变。"},
        en={"Mingbaidao · Taro Mochi Milk Tea","Soft mochi and creamy taro fill even the tiniest cracks.\n\nRepair · Today, see surface damage and polish to 0% at twice the speed and radius. Inject Repair Grease twice as fast. Hold to reach deeper and cover about twice the radius. Grade limits still apply."}},
    {key="catalysis",id="AbyssalTea_Catalysis",
        zh={"茗百道·四季春","春芽在杯中舒展，岩层里的四季也随之流转。\n\n矿物催化 · 今日仓储中特殊矿物的转化速度提升至 10 倍。吞食、损耗与腐化传播也会同步加速。"},
        en={"Mingbaidao · Four Seasons Spring","As the buds unfurl in your cup, the seasons turn deep in the rock.\n\nMineral Catalysis · Special minerals in storage transform at 10× speed today. Feeding, material loss and the spread of corruption also accelerate."}}
}
for _,drink in ipairs(drinks) do
    drink.zh[2]=drink.zh[2].."\n每日限用一次，可与其他嗜好品同日享用。"
    drink.en[2]=drink.en[2].."\nOnce per day. Can be combined with other Indulgences."
    drink.price,drink.stock=5000,3
end
return drinks

plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("audio_pack")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}

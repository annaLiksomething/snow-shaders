Shader "Custom/gouraud-snow"
{
    Properties
    {
        [MainColor] _BaseColor("Base Color", Color) = (1, 0, 0, 1)
        [MainTexture] _BaseMap("Base Map", 2D) = "white"{}

        _SnowColor ("Snow Color", Color) = (1,1,1,1)
        _SnowThreshold ("Snow Threshold", Range(0,1)) = 0.7
        _SnowAmount ("Snow Amount", Range(0,1)) = 1.0
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv : TEXCOORD0;
                float3 normalOS : NORMAL;
            };

            struct Varyings
            {
                float4 positionHCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 positionWS : TEXCOORD1; //world space position
                float3 normalWS : TEXCOORD4;
                float NdotL : TEXCOORD2; //we calculate it for vertex so it has to be here
                float snowFactor : TEXCOORD3;
            };

            TEXTURE2D(_BaseMap);
            SAMPLER(sampler_BaseMap);

            CBUFFER_START(UnityPerMaterial)
                half4 _BaseColor;
                float4 _BaseMap_ST;
                half4 _SnowColor;
                float _SnowThreshold;
                float _SnowAmount;
            CBUFFER_END

            Varyings vert(Attributes IN)
            {
                Varyings OUT;

                OUT.positionHCS = TransformObjectToHClip(IN.positionOS.xyz);
                OUT.positionWS = TransformObjectToWorld(IN.positionOS.xyz);
            
                OUT.uv = TRANSFORM_TEX(IN.uv, _BaseMap);
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);

                Light mainLight = GetMainLight();
                float3 lightDir = normalize(mainLight.direction);

                float NdotL = max(dot(lightDir, OUT.normalWS), 0.0);
                OUT.NdotL = NdotL;
                float3 worldUp = float3(0,1,0);
                float snowFactor = dot(OUT.normalWS, worldUp);//calculate snow factor for each vertext, unity will interpolate for us
                OUT.snowFactor = snowFactor;
                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                // Base texture color
                half4 baseColor = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, IN.uv) * _BaseColor;
               
                //The lower the threshold the more snow on slanted surfaces
                float snowMask = step(_SnowThreshold, IN.snowFactor); //returns 1 if snowFactor > _SnowThreshold 
                snowMask *= _SnowAmount; //opacity
                // Blend base and snow colors
                float3 surfaceColor = lerp(baseColor.rgb, _SnowColor.rgb, snowMask);
                float3 finalColor = surfaceColor * IN.NdotL;
                return half4(finalColor, 1.0);

            }

            ENDHLSL
        }
    }
}
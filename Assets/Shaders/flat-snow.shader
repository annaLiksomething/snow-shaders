Shader "Custom/flat-snow"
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
            #pragma require derivatives //we need it to calculate cross product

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

                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                // Base texture color
                half4 baseColor = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, IN.uv) * _BaseColor;

                // calculate face normal, unity default interpolizes
                float3 crossVec = cross(ddy(IN.positionWS), ddx(IN.positionWS));
                float3 faceNormal = crossVec / (length(crossVec) + 1e-6);   //normalise and avoid division by 0
               

                // Get main light source
                Light mainLight = GetMainLight();
                float3 lightDir = normalize(mainLight.direction);
                

                // Compute Lambert diffusion
                float NdotL = max(dot(lightDir, faceNormal), 0.0);


                // Snow Mask math - put snow on the faces that look upwards
                float3 worldUp = float3(0,1,0);
                float snowFactor = dot(faceNormal, worldUp); //if it looks up - dot product is 0 (orthogonal)

                //The lower the threshold the more snow on slanted surfaces
                float snowMask = step(_SnowThreshold, snowFactor); //returns 1 if snowFactor > _SnowThreshold 
                snowMask *= _SnowAmount; //opacity
                // Blend base and snow colors
                float3 surfaceColor = lerp(baseColor.rgb, _SnowColor.rgb, snowMask);
                float3 finalColor = surfaceColor * NdotL;
                return half4(finalColor, 1.0);
            }

            ENDHLSL
        }
    }
}
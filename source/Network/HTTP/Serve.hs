{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}

module Network.HTTP.Serve where

import Data.Aeson (encode)
import Data.String (fromString)
import Data.DPM.Database (Index, search)
import Data.Text qualified as T
import Network.DPM.Source (Result(..))
import Network.HTTP.Types (hAllow, hContentType, methodGet, status200, status404, status405)
import Network.Wai (Application, Request (pathInfo, requestMethod), responseLBS)
import Network.Wai.Handler.Warp (defaultSettings, runSettings, setHost, setPort)
import Network.Wai.Handler.WarpTLS (runTLS, tlsSettings)
import Data.DPM.Manifest (Manifest(..))

app :: Index -> Application
app index req respond
  | requestMethod req /= methodGet =
      respond $
        responseLBS
          status405
          [(hAllow, "GET")]
          "Method not allowed"
  | otherwise =
      case pathInfo req of
        ["search", query] ->
          let results = map (\(h, m) -> Result m.name m.description m.version h) (search (T.unpack query) index)
           in respond $
                responseLBS
                  status200
                  [(hContentType, "application/json")]
                  (encode results)
        _ ->
          respond $ responseLBS status404 [] "Not found"

run :: (String, Int) -> Maybe (String, String) -> Index -> IO ()
run (host, port) mtls index = do
  putStrLn $ "Source is listening on " ++ address ++ ":" ++ show port
  case mtls of
    Just (cert, key) -> runTLS (tlsSettings cert key) settings $ app index
    Nothing -> runSettings settings $ app index
  where
    address
      | ':' `elem` host = "[" ++ host ++ "]"
      | otherwise = host

    settings =
      setHost (fromString host) $
        setPort
          port
          defaultSettings

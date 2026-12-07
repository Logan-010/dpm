{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE ScopedTypeVariables #-}

module Network.HTTP.Serve where

import Control.Exception (Handler (..), IOException, catches)
import Crypto.DPM (decodeHex)
import Data.Aeson (encode)
import Data.ByteString.Lazy qualified as LBS
import Data.DPM.Database (Index, search)
import Data.DPM.Manifest (Hash, Manifest (..), newHash)
import Data.Map qualified as M
import Data.String (fromString)
import Data.Text qualified as T
import Network.DPM.Source (Result (..), fetch, newClient)
import Network.HTTP.Client (HttpException, Manager)
import Network.HTTP.Types (hAllow, hContentType, methodGet, status200, status404, status405)
import Network.HTTP.Types.Status (status400)
import Network.Wai (Application, Request (pathInfo, requestMethod), responseLBS)
import Network.Wai.Handler.Warp (defaultSettings, runSettings, setHost, setPort)
import Network.Wai.Handler.WarpTLS (runTLS, tlsSettings)
import System.FilePath ((</>))

eitherToMaybe :: Either a b -> Maybe b
eitherToMaybe = either (const Nothing) Just

fetchFromSources :: Manager -> [String] -> Hash -> IO (Maybe LBS.ByteString)
fetchFromSources _ [] _ = pure Nothing
fetchFromSources manager (source : sources) h =
  (Just <$> fetch manager source h)
    `catches` [ Handler (\(_ :: HttpException) -> retry),
                Handler (\(_ :: IOException) -> retry)
              ]
  where
    retry = fetchFromSources manager sources h

app :: FilePath -> Index -> Manager -> [String] -> Application
app base index manager sources req respond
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
        ["fetch", packageHash] ->
          let tstr = T.unpack packageHash
           in case decodeHex tstr >>= eitherToMaybe . newHash of
                Nothing ->
                  respond $ responseLBS status400 [] "Invalid hash"
                Just h -> case M.lookup h index of
                  Just _ ->
                    LBS.readFile (base </> tstr) >>= \f -> respond $ responseLBS status200 [] f
                  Nothing -> do
                    package <- fetchFromSources manager sources h
                    case package of
                      Just f -> respond $ responseLBS status200 [] f
                      Nothing -> respond $ responseLBS status404 [] "No package found"
        _ ->
          respond $
            responseLBS status404 [] "Not found"

run :: (String, Int) -> Maybe (String, String) -> FilePath -> Index -> [String] -> IO ()
run (host, port) mtls base index sources = do
  manager <- newClient
  putStrLn $ "Source is listening on " ++ address ++ ":" ++ show port
  case mtls of
    Just (cert, key) -> runTLS (tlsSettings cert key) settings $ app base index manager sources
    Nothing -> runSettings settings $ app base index manager sources
  where
    address
      | ':' `elem` host = "[" ++ host ++ "]"
      | otherwise = host

    settings =
      setHost (fromString host) $
        setPort
          port
          defaultSettings

module Network.HTTP.Serve where

import Network.Wai (Application)
import Network.Wai.Handler.Warp (defaultSettings, runSettings, setHost, setPort)
import Network.Wai.Handler.WarpTLS (runTLS, tlsSettings)

run :: (String, Int) -> Maybe (String, String) -> Application -> IO ()
run (host, port) mtls =
  case mtls of
    Just (cert, key) -> runTLS (tlsSettings cert key) settings
    Nothing -> runSettings settings
  where
    settings =
      setHost (read host) $
        setPort
          port
          defaultSettings

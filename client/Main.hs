module Main (main) where

import Args qualified as AG
import System.Environment (getArgs)
import System.IO (hPutStrLn, stderr)
import Install (install)

main :: IO ()
main =
  getArgs >>= \args -> case AG.parse args of
    Left e -> hPutStrLn stderr $ "Parser error: " ++ e
    Right c
      | AG.help c -> displayHelp
      | AG.version c -> hPutStrLn stderr AG.versionStr
      | otherwise -> case AG.subcommand c of
          Just (AG.Install packages) -> mapM_ install packages
          Nothing -> displayHelp
  where
    displayHelp = hPutStrLn stderr AG.helpStr

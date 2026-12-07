{-# LANGUAGE DuplicateRecordFields #-}

module Data.Args
  ( Arg,
    Value (..),
    ValueCallback,
    Parser,
    ParseResult (..),
    newParser,
    newSubcommand,
    parse,
  )
where

import Data.List (find)

type Arg = [String]

data Value
  = String String
  | Integer Integer
  | Bool Bool
  | Decimal Double
  deriving (Show, Eq)

type ValueCallback = String -> Either String Value

data Parser = Parser
  { name :: String,
    args :: [(Arg, Maybe ValueCallback)],
    subcommands :: [Parser]
  }

data ParseResult = ParseResult
  { args :: [(Arg, Value)],
    positional :: [String],
    subcommand :: Maybe (String, ParseResult)
  }
  deriving (Show, Eq)

newParser :: [(Arg, Maybe ValueCallback)] -> [Parser] -> Parser
newParser = newSubcommand "__ROOT__"

newSubcommand :: String -> [(Arg, Maybe ValueCallback)] -> [Parser] -> Parser
newSubcommand commandName args subcommands
  | null commandName = error "Empty subcommand name"
  | any (null . innerArg) args = error "Arg has no names"
  | any (any null . innerArg) args = error "Empty arg name"
  | hasDupes $ concatMap innerArg args = error "Duplicate arg names"
  | hasDupes $ map name subcommands = error "Duplicate subcommand names"
  | hasDupes $ concatMap innerArg args ++ map name subcommands = error "Arg and subcommand share a duplicate name"
  | otherwise = Parser commandName args subcommands
  where
    innerArg (s, _) = s

    duplicates [] = []
    duplicates (x : xs)
      | x `elem` xs = x : duplicates (filter (/= x) xs)
      | otherwise = duplicates xs

    hasDupes = not . null . duplicates

parse :: Parser -> [String] -> Either String ParseResult
parse Parser {args = argSpecs, subcommands = commands} =
  parse' (ParseResult [] [] Nothing)
  where
    finish (ParseResult as ps ss) = ParseResult (reverse as) (reverse ps) ss

    parse' :: ParseResult -> [String] -> Either String ParseResult
    parse' result@(ParseResult as ps ss) values = case values of
      [] -> Right (finish result)
      "--" : rest -> Right (ParseResult (reverse as) (reverse ps ++ rest) ss)
      h : t -> case find (\(aliases, _) -> h `elem` aliases) argSpecs of
        Just (arg, Just callback) -> case t of
          value : rest -> do
            parsed <- callback value
            parse' (ParseResult ((arg, parsed) : as) ps ss) rest
          [] -> Left ("Missing arg value: " ++ h)
        Just (arg, Nothing) ->
          parse' (ParseResult ((arg, Bool True) : as) ps ss) t
        Nothing -> case find ((== h) . name) commands of
          Just child -> do
            parsed <- parse child t
            Right (finish (ParseResult as ps (Just (h, parsed))))
          _ -> parse' (ParseResult as (h : ps) ss) t

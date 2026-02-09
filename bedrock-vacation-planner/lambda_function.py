import json

def lambda_handler(event, context):
    # 1. Log the incoming event so we can see exactly what Bedrock sent
    print("RECEIVED EVENT:", json.dumps(event))

    # Initialize response structure
    response_body = {"TEXT": {"body": "Error processing request"}}
    
    try:
        # 2. Safe Parsing: Handle cases where keys might be missing
        action_group = event.get('actionGroup', 'unknownGroup')
        function = event.get('function', 'unknownFunction')
        parameters = event.get('parameters', [])

        # Helper to parse parameters into a dictionary
        params = {p['name']: p['value'] for p in parameters}
        print(f"PARSED PARAMS: {params}")

        # 3. Logic
        if function == 'get_weather':
            location = params.get('location', 'Unknown')
            if "London" in location:
                result = {"location": location, "weather": "Rainy, 15°C"}
            elif "Paris" in location:
                result = {"location": location, "weather": "Sunny, 22°C"}
            else:
                result = {"location": location, "weather": "Sunny, 25°C"}
            
            response_body = {"TEXT": {"body": json.dumps(result)}}

        elif function == 'get_attractions':
            location = params.get('location', 'Unknown')
            if "London" in location:
                result = ["Big Ben", "Tower Bridge", "British Museum"]
            elif "Paris" in location:
                result = ["Eiffel Tower", "Louvre"]
            else:
                result = ["Central Park"]
            
            response_body = {"TEXT": {"body": json.dumps(result)}}
        
        else:
            print(f"ERROR: Unknown function '{function}'")

        # 4. Construct Final Response
        action_response = {
            'actionGroup': action_group,
            'function': function,
            'functionResponse': {
                'responseBody': response_body
            }
        }
        
        print("SENDING RESPONSE:", json.dumps(action_response))
        return action_response

    except Exception as e:
        print(f"CRITICAL ERROR: {str(e)}")
        # Return a clean error so Bedrock doesn't just hang
        return {
            'actionGroup': event.get('actionGroup', ''),
            'function': event.get('function', ''),
            'functionResponse': {
                'responseBody': {
                    "TEXT": {"body": f"The Agent failed with error: {str(e)}"}
                }
            }
        }
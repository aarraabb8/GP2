# Feature inventory

Made from the code by `qa/automated-tests/lib/inventory.js` at commit dc1a3b2. Do not edit by hand.

| What | In the code | Reachable from main.dart |
|---|---|---|
| Screens, sheets and dialogs (own class) | 163 | 159 |
| Controls with their own action | 885 | 869 |
| Controls that only pass an action on | 100 | |
| Inline dialogs, sheets and pickers | 56 | |
| Form fields | 88 | |
| Server functions used | 87 | app 70, admin 17 |
| Tables and views used by the app | 20 | |
| Admin pages | 20 | |
| Admin controls | 99 | |

"Not reachable" means that no file imported from main.dart uses the file.

## Roles

Guest, tourist, guide, home cook, transport provider, organiser of a local group (a tourist account with an approved group), admin (admin site), and the separate demo build (tourist, guide, transport provider on the device only).

## Features

### activities

44 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ActivitiesScreen | features/activities/screens/activity_screens.dart:94 | 5 | yes |
| ActivityScreen | features/activities/screens/activity_screens.dart:218 | 8 | yes |
| MyGroupScreen | features/activities/screens/group_screens.dart:49 | 7 | yes |
| GroupFormScreen | features/activities/screens/group_screens.dart:224 | 5 | yes |
| ActivityFormScreen | features/activities/screens/group_screens.dart:382 | 12 | yes |
| ManageActivityScreen | features/activities/screens/group_screens.dart:543 | 6 | yes |

### ai_planner

11 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| AiPlannerScreen | features/ai_planner/screens/ai_planner_screen.dart:73 | 7 | **no** |
| AiPlanScreen | features/ai_planner/screens/ai_plan_screen.dart:75 | 3 | **no** |

### assistant

24 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| AssistantScreen | features/assistant/screens/assistant_screen.dart:123 | 6 | yes |
| KnowledgeScreen | features/assistant/screens/assistant_screen.dart:391 | 3 | yes |
| TasteScreen | features/assistant/widgets/suggestion_list.dart:201 | 3 | yes |

### authentication

47 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| AccountRecoveryScreen | features/authentication/screens/account_recovery_screen.dart:235 | 6 | yes |
| AllSetScreen | features/authentication/screens/all_set_screen.dart:524 | 2 | yes |
| AuthGate | features/authentication/screens/auth_gate.dart:95 | 0 | yes |
| InterestsScreen | features/authentication/screens/interests_screen.dart:189 | 3 | yes |
| LoginScreen | features/authentication/screens/login_screen.dart:205 | 10 | yes |
| OtpVerificationScreen | features/authentication/screens/otp_verification_screen.dart:263 | 5 | yes |
| SignUpScreen | features/authentication/screens/signup_screen.dart:348 | 8 | yes |
| SplashScreen | features/authentication/screens/splash_screen.dart:59 | 0 | yes |
| WelcomeScreen | features/authentication/screens/welcome_screen.dart:27 | 5 | yes |
| WhereToScreen | features/authentication/screens/where_to_screen.dart:465 | 4 | yes |

### bookings

112 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| BookingConfirmationScreen | features/bookings/screens/booking_confirmation_screen.dart:18 | 2 | yes |
| ConversationsScreen | features/bookings/screens/booking_messages_screens.dart:113 | 3 | yes |
| ConversationScreen | features/bookings/screens/booking_messages_screens.dart:202 | 3 | yes |
| ReviewTripScreen | features/bookings/screens/booking_support_screens.dart:134 | 2 | yes |
| ComplaintScreen | features/bookings/screens/booking_support_screens.dart:221 | 3 | yes |
| _DeclineDialog | features/bookings/screens/booking_support_screens.dart:409 | 3 | yes |
| CheckInScreen | features/bookings/screens/check_in_screen.dart:142 | 10 | yes |
| CodeScannerScreen | features/bookings/screens/code_scanner_screen.dart:43 | 0 | yes |
| GroupTripsScreen | features/bookings/screens/group_trips_screen.dart:67 | 6 | yes |
| _FilterSheet | features/bookings/screens/group_trips_screen.dart:188 | 5 | yes |
| GroupTripDetailScreen | features/bookings/screens/group_trips_screen.dart:377 | 1 | yes |
| GroupBookingScreen | features/bookings/screens/group_trips_screen.dart:631 | 6 | yes |
| GuideTripsScreen | features/bookings/screens/guide_trips_screen.dart:43 | 3 | yes |
| ManageTripScreen | features/bookings/screens/guide_trips_screen.dart:170 | 1 | yes |
| CreateGroupTripScreen | features/bookings/screens/guide_trips_screen.dart:489 | 16 | yes |
| MyBookingsScreen | features/bookings/screens/my_bookings_screen.dart:67 | 4 | yes |
| BookingDetailScreen | features/bookings/screens/my_bookings_screen.dart:224 | 2 | yes |
| CancelBookingScreen | features/bookings/screens/my_bookings_screen.dart:585 | 5 | yes |
| PrivateGuideScreen | features/bookings/screens/private_guide_screen.dart:260 | 13 | yes |
| ConfirmTripScreen | features/bookings/screens/trip_day_screens.dart:50 | 2 | yes |

### cooks

62 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| HomeCooksScreen | features/cooks/screens/cook_screens.dart:44 | 2 | yes |
| CookScreen | features/cooks/screens/cook_screens.dart:105 | 3 | yes |
| FoodOrderScreen | features/cooks/screens/cook_screens.dart:298 | 5 | yes |
| FoodOrderStatusScreen | features/cooks/screens/cook_screens.dart:425 | 5 | yes |
| CookWorkspaceScreen | features/cooks/screens/cook_workspace_screen.dart:72 | 4 | yes |
| CookOrderScreen | features/cooks/screens/cook_workspace_screen.dart:298 | 3 | yes |
| _PriceDialog | features/cooks/screens/cook_workspace_screen.dart:460 | 3 | yes |
| AddDishScreen | features/cooks/screens/cook_workspace_screen.dart:522 | 5 | yes |
| ChooseCookScreen | features/cooks/screens/guide_food.dart:231 | 3 | yes |

### core/brand

1 controls.

### core/demo

9 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| DemoRoleScreen | core/demo/demo_role_screen.dart:91 | 3 | yes |

### core/navigation

6 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| RootShell | core/navigation/root_shell.dart:120 | 2 | yes |

### core/widgets

4 controls.

### discover

68 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ExploreScreen | features/discover/screens/explore_screen.dart:22 | 3 | yes |
| FiltersScreen | features/discover/screens/filters_screen.dart:81 | 5 | yes |
| GalleryScreen | features/discover/screens/gallery_screen.dart:13 | 2 | yes |
| HomeScreen | features/discover/screens/home_screen.dart:215 | 20 | yes |
| LocationPermissionScreen | features/discover/screens/location_permission_screen.dart:7 | 2 | **no** |
| MapScreen | features/discover/screens/map_screen.dart:65 | 4 | yes |
| PlaceDetailsScreen | features/discover/screens/place_details_screen.dart:41 | 3 | yes |
| ResultsScreen | features/discover/screens/results_screen.dart:121 | 7 | yes |
| SavedScreen | features/discover/screens/saved_screen.dart:27 | 2 | yes |
| SearchScreen | features/discover/screens/search_screen.dart:89 | 6 | yes |

### emergency

18 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| EmergencyScreen | features/emergency/emergency_screen.dart:122 | 10 | yes |
| _SafetySheet | features/emergency/trip_safety.dart:109 | 7 | yes |

### experience_requests

45 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| TravellerRequestsScreen | features/experience_requests/screens/local_screens.dart:98 | 5 | yes |
| TravellerRequestScreen | features/experience_requests/screens/local_screens.dart:219 | 5 | yes |
| OfferFormScreen | features/experience_requests/screens/local_screens.dart:421 | 5 | yes |
| ExperienceFormScreen | features/experience_requests/screens/traveller_screens.dart:135 | 8 | yes |
| MyExperienceRequestsScreen | features/experience_requests/screens/traveller_screens.dart:305 | 2 | yes |
| ExperienceRequestScreen | features/experience_requests/screens/traveller_screens.dart:396 | 10 | yes |
| ExperienceOfferScreen | features/experience_requests/screens/traveller_screens.dart:705 | 2 | yes |
| ChooseOfferScreen | features/experience_requests/screens/traveller_screens.dart:808 | 2 | yes |

### experiences

6 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ExperiencesScreen | features/experiences/screens/experiences_screen.dart:52 | 4 | yes |

### explore

6 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| PlacesExploreScreen | features/explore/places_explore_screen.dart:67 | 6 | yes |

### food

9 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| RestaurantsScreen | features/food/screens/restaurants_screen.dart:86 | 5 | yes |
| RestaurantDetailScreen | features/food/screens/restaurants_screen.dart:206 | 4 | yes |

### guide_partner_signup

5 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| GuidePartnerSignupScreen | features/guide_partner_signup/guide_partner_signup.dart:467 | 3 | yes |

### guides_providers

26 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| GuidesScreen | features/guides_providers/screens/guides_screen.dart:21 | 3 | yes |
| GuideDetailsScreen | features/guides_providers/screens/guide_details_screen.dart:334 | 6 | yes |
| LiveGuideScreen | features/guides_providers/screens/live_guides_view.dart:183 | 2 | yes |
| LocalsScreen | features/guides_providers/screens/locals_screen.dart:32 | 3 | yes |
| LocalFoodScreen | features/guides_providers/screens/local_food_screen.dart:23 | 1 | yes |
| PackagesScreen | features/guides_providers/screens/packages_screen.dart:23 | 3 | yes |
| PackageDetailsScreen | features/guides_providers/screens/package_details_screen.dart:18 | 0 | yes |
| ProviderDetailsScreen | features/guides_providers/screens/provider_details_screen.dart:18 | 1 | yes |
| ReviewsScreen | features/guides_providers/screens/reviews_screen.dart:69 | 1 | yes |
| TransportScreen | features/guides_providers/screens/transport_screen.dart:24 | 1 | yes |
| VerificationScreen | features/guides_providers/screens/verification_screen.dart:19 | 0 | **no** |
| GpPage | features/guides_providers/widgets/guides_widgets.dart:28 | 0 | yes |

### hidden_gems

9 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| GemStoryScreen | features/hidden_gems/screens/gem_story_screen.dart:60 | 2 | yes |
| HiddenGemsScreen | features/hidden_gems/screens/hidden_gems_screen.dart:38 | 4 | yes |

### impact

1 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ImpactScreen | features/impact/screens/impact_screen.dart:56 | 1 | yes |

### map

38 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ExploreMapScreen | features/map/screens/explore_map_screen.dart:277 | 13 | yes |
| TripMapScreen | features/map/screens/trip_map_screen.dart:195 | 15 | yes |
| _TownsSheet | features/map/screens/trip_map_screen.dart:435 | 2 | yes |

### marketplace

4 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ListingDetailScreen | features/marketplace/listing_detail_screen.dart:111 | 4 | yes |

### missions

61 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| DiscoveryMapScreen | features/missions/screens/discovery_map_screen.dart:105 | 4 | yes |
| PointSheet | features/missions/screens/discovery_map_screen.dart:272 | 2 | yes |
| MissionCameraScreen | features/missions/screens/mission_camera_screen.dart:238 | 17 | yes |
| MissionVisitScreen | features/missions/screens/mission_visit_screen.dart:25 | 2 | yes |
| OfflineMapsScreen | features/missions/screens/offline_maps_screen.dart:86 | 6 | yes |
| ManageDownloadsScreen | features/missions/screens/offline_maps_screen.dart:461 | 7 | yes |
| PhotoConfirmScreen | features/missions/screens/photo_confirm_screen.dart:80 | 3 | yes |
| ProvisionalStampScreen | features/missions/screens/provisional_stamp_screen.dart:32 | 2 | yes |
| SyncStatusScreen | features/missions/screens/sync_status_screen.dart:58 | 2 | yes |
| TripHistoryScreen | features/missions/screens/trip_history_screen.dart:54 | 0 | yes |

### notifications

3 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| NotificationsScreen | features/notifications/screens/notifications_screen.dart:16 | 0 | yes |

### passport

55 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| MyExperiencesScreen | features/passport/screens/experience_screens.dart:54 | 2 | yes |
| DocumentExperienceScreen | features/passport/screens/experience_screens.dart:240 | 5 | yes |
| ExperienceStatusScreen | features/passport/screens/experience_screens.dart:392 | 3 | yes |
| RegionScreen | features/passport/screens/passport_detail_screens.dart:53 | 4 | yes |
| StampDetailScreen | features/passport/screens/passport_detail_screens.dart:193 | 4 | yes |
| _MemorySheet | features/passport/screens/passport_detail_screens.dart:389 | 3 | yes |
| CheckInScreen | features/passport/screens/passport_detail_screens.dart:525 | 10 | yes |
| LocationCheckInScreen | features/passport/screens/passport_detail_screens.dart:607 | 2 | yes |
| StampCollectedScreen | features/passport/screens/passport_detail_screens.dart:706 | 2 | yes |
| AchievementsScreen | features/passport/screens/passport_detail_screens.dart:800 | 1 | yes |
| VisitHistoryScreen | features/passport/screens/passport_detail_screens.dart:858 | 1 | yes |
| PassportScreen | features/passport/screens/passport_screen.dart:138 | 13 | yes |
| LevelPointsScreen | features/passport/screens/progress_screens.dart:317 | 2 | yes |
| PointsHistoryScreen | features/passport/screens/progress_screens.dart:428 | 0 | yes |
| LevelReachedScreen | features/passport/screens/progress_screens.dart:540 | 1 | yes |
| ChallengesScreen | features/passport/screens/progress_screens.dart:590 | 0 | yes |
| ChallengeDetailScreen | features/passport/screens/progress_screens.dart:635 | 1 | yes |

### payments

4 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| TestPaymentScreen | features/payments/test_payment_screen.dart:124 | 4 | yes |

### planner

31 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ChangePlanScreen | features/planner/screens/change_plan_screen.dart:87 | 6 | yes |
| TripPlannerScreen | features/planner/screens/plan_screen.dart:409 | 21 | yes |

### profile

20 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ProfileScreen | features/profile/screens/profile_screen.dart:107 | 9 | yes |
| EditProfileScreen | features/profile/screens/profile_settings_screens.dart:89 | 2 | yes |
| ChangePasswordScreen | features/profile/screens/profile_settings_screens.dart:178 | 5 | yes |
| PrivacySecurityScreen | features/profile/screens/profile_settings_screens.dart:250 | 1 | yes |
| HelpSupportScreen | features/profile/screens/profile_settings_screens.dart:319 | 0 | yes |
| SendFeedbackScreen | features/profile/screens/profile_settings_screens.dart:398 | 3 | yes |
| AboutScreen | features/profile/screens/profile_settings_screens.dart:433 | 0 | yes |
| TermsScreen | features/profile/screens/profile_settings_screens.dart:462 | 0 | yes |

### provider

21 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| ProviderWorkspaceScreen | features/provider/provider_workspace_screen.dart:141 | 15 | yes |
| NewListingScreen | features/provider/provider_workspace_screen.dart:505 | 2 | yes |

### rewards

22 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| PointsRewardsScreen | features/rewards/screens/rewards_screens.dart:92 | 5 | yes |
| LedgerScreen | features/rewards/screens/rewards_screens.dart:217 | 1 | yes |
| RewardsCatalogScreen | features/rewards/screens/rewards_screens.dart:264 | 2 | yes |
| RewardDetailScreen | features/rewards/screens/rewards_screens.dart:362 | 4 | yes |
| VoucherScreen | features/rewards/screens/rewards_screens.dart:456 | 4 | yes |
| VouchersScreen | features/rewards/screens/rewards_screens.dart:573 | 2 | yes |
| CompletedScreen | features/rewards/screens/rewards_screens.dart:623 | 3 | yes |

### suggest_place

13 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| SuggestPlaceScreen | features/suggest_place/suggest_place_screen.dart:127 | 12 | yes |
| SuggestionSentScreen | features/suggest_place/suggest_place_screen.dart:303 | 1 | yes |
| MySuggestionsScreen | features/suggest_place/suggest_place_screen.dart:348 | 0 | yes |

### transport

67 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| GettingThereScreen | features/transport/screens/getting_there_screen.dart:96 | 6 | yes |
| CompareWaysScreen | features/transport/screens/getting_there_screen.dart:236 | 4 | yes |
| RouteStepsScreen | features/transport/screens/getting_there_screen.dart:367 | 4 | yes |
| RideOffersScreen | features/transport/screens/ride_screens.dart:85 | 1 | yes |
| RideOfferScreen | features/transport/screens/ride_screens.dart:255 | 2 | yes |
| RideStatusScreen | features/transport/screens/ride_screens.dart:376 | 6 | yes |
| _ProblemDialog | features/transport/screens/ride_screens.dart:513 | 2 | yes |
| ConfirmRideScreen | features/transport/screens/ride_screens.dart:554 | 2 | yes |
| TransportEstimatorScreen | features/transport/screens/transport_estimator_screen.dart:57 | 5 | yes |
| TransportWorkspaceScreen | features/transport/screens/transport_workspace_screen.dart:64 | 4 | yes |
| ProviderRideScreen | features/transport/screens/transport_workspace_screen.dart:286 | 4 | yes |
| _DriverDialog | features/transport/screens/transport_workspace_screen.dart:396 | 4 | yes |
| FinishRideScreen | features/transport/screens/transport_workspace_screen.dart:437 | 2 | yes |
| NewOfferScreen | features/transport/screens/transport_workspace_screen.dart:611 | 10 | yes |

### trips

33 controls.

| Screen | File | Controls | Reachable |
|---|---|---|---|
| MyTripsScreen | features/trips/screens/my_trips_screen.dart:109 | 16 | yes |
| TripDetailsScreen | features/trips/screens/trip_details_screen.dart:110 | 9 | yes |

## Server functions

| Function | Used by | Files |
|---|---|---|
| activity_board | app | features/activities/data/activity_store.dart |
| activity_people | app | features/activities/data/activity_store.dart |
| add_ride_offer | app | features/transport/data/ride_store.dart |
| admin_send_notification | admin | admin_web/src/data/liveApi.ts |
| advance_food_order | app | features/cooks/data/cook_store.dart |
| answer_food_order | app | features/cooks/data/cook_store.dart |
| answer_ride | app | features/transport/data/ride_store.dart |
| book_group_trip | app | features/bookings/data/booking_remote.dart |
| booking_conversation | app | features/bookings/data/booking_messages.dart |
| cancel_activity | app | features/activities/data/activity_store.dart |
| cancel_experience | app | features/experience_requests/data/experience_store.dart |
| cancel_food_order | app | features/cooks/data/cook_store.dart |
| cancel_ride | app | features/transport/data/ride_store.dart |
| check_guide_availability | app | features/bookings/data/booking_remote.dart |
| check_in_booking | app | features/bookings/data/attendance_store.dart |
| check_voucher | admin | admin_web/src/data/liveApi.ts |
| choose_experience_offer | app | features/experience_requests/data/experience_store.dart |
| close_experience_request | app | features/experience_requests/data/experience_store.dart |
| close_service_report | admin | admin_web/src/pages/Services.tsx |
| confirm_experience | app | features/experience_requests/data/experience_store.dart |
| confirm_ride | app | features/transport/data/ride_store.dart |
| cook_orders | app | features/cooks/data/cook_store.dart |
| decline_experience_offer | app | features/experience_requests/data/experience_store.dart |
| experience_board | app | features/experience_requests/data/experience_store.dart |
| file_complaint | app | features/bookings/data/booking_support.dart |
| finish_ride | app | features/transport/data/ride_store.dart |
| flag_review | admin | admin_web/src/data/liveApi.ts |
| guide_attendance | app | features/bookings/data/attendance_store.dart |
| guide_profiles | app | features/guides_providers/data/guide_directory.dart, features/guides_providers/models/guide_profile.dart |
| home_cooks | app | features/cooks/data/cook_store.dart |
| impact_totals | admin | admin_web/src/data/liveApi.ts |
| join_activity | app | features/activities/data/activity_store.dart |
| leave_activity | app | features/activities/data/activity_store.dart |
| mark_attendance | app | features/activities/data/activity_store.dart |
| mark_booking_absent | app | features/bookings/data/attendance_store.dart |
| mark_feedback_reviewed | admin | admin_web/src/data/liveApi.ts |
| moderate_review | admin | admin_web/src/data/liveApi.ts |
| my_activities | app | features/activities/data/activity_store.dart |
| my_activity_group | app | features/activities/data/activity_store.dart |
| my_booking_code | app | features/bookings/data/attendance_store.dart |
| my_conversations | app | features/bookings/data/booking_messages.dart |
| my_experience_offers | app | features/experience_requests/data/experience_store.dart |
| my_experience_requests | app | features/experience_requests/data/experience_store.dart |
| my_experience_roles | app | features/experience_requests/data/experience_store.dart |
| my_food_orders | app | features/cooks/data/cook_store.dart |
| my_impact | app | features/impact/data/impact_store.dart |
| my_kitchen | app | features/cooks/data/cook_store.dart |
| my_left_activities | app | features/activities/data/activity_store.dart |
| my_points | app | features/rewards/data/rewards_store.dart |
| my_ride_days_off | app | features/transport/data/ride_store.dart |
| my_ride_offers | app | features/transport/data/ride_store.dart |
| my_rides | app | features/transport/data/ride_store.dart |
| place_food_order | app | features/cooks/data/cook_store.dart |
| provider_rides | app | features/transport/data/ride_store.dart |
| remove_experience_request | admin | admin_web/src/pages/Experiences.tsx |
| report_service_problem | app | features/activities/data/activity_store.dart, features/cooks/data/cook_store.dart, features/experience_requests/data/experience_store.dart |
| request_booking_cancellation | app | features/bookings/data/booking_remote.dart |
| request_private_guide | app | features/bookings/data/booking_remote.dart |
| request_ride | app | features/transport/data/ride_store.dart |
| resolve_complaint | admin | admin_web/src/data/liveApi.ts |
| respond_to_booking | app | features/bookings/data/booking_support.dart |
| review_activity | admin | admin_web/src/pages/Services.tsx |
| review_activity_group | admin | admin_web/src/pages/Services.tsx |
| review_group_trip | admin | admin_web/src/data/liveApi.ts |
| review_registration | admin | admin_web/src/data/liveApi.ts |
| review_ride_offer | admin | admin_web/src/pages/Services.tsx |
| ride_board | app | features/transport/data/ride_store.dart |
| save_activity | app | features/activities/data/activity_store.dart |
| save_activity_group | app | features/activities/data/activity_store.dart |
| save_dish | app | features/cooks/data/cook_store.dart |
| save_kitchen | app | features/cooks/data/cook_store.dart |
| save_reward | admin | admin_web/src/pages/Services.tsx |
| send_booking_message | app | features/bookings/data/booking_messages.dart |
| send_experience_offer | app | features/experience_requests/data/experience_store.dart |
| send_experience_request | app | features/experience_requests/data/experience_store.dart |
| set_account_status | admin | admin_web/src/data/liveApi.ts |
| set_cook_day_off | app | features/cooks/data/cook_store.dart |
| set_ride_day_off | app | features/transport/data/ride_store.dart |
| set_ride_offer_paused | app | features/transport/data/ride_store.dart |
| submit_discovery_visit | app | features/missions/services/mission_backend.dart |
| submit_review | app | features/bookings/data/booking_support.dart |
| take_reward | app | features/rewards/data/rewards_store.dart |
| trip_participants | app | features/bookings/data/booking_remote.dart |
| update_setting | admin | admin_web/src/data/liveApi.ts |
| use_voucher | app | features/rewards/data/rewards_store.dart |
| verify_check_in | app | features/passport/data/passport_repository.dart, features/passport/data/supabase_passport_repository.dart, features/passport/screens/passport_detail_screens.dart |
| withdraw_experience_offer | app | features/experience_requests/data/experience_store.dart |

## Tables and views read or written by the app

app_bookings, app_feedback, booking_settings, destinations, discovery_points, discovery_visits, group_trips, group_trips_public, guides, my_bookings, notifications, passport_user_stamps, photos, place_suggestions, planner_places, registration_requests, reviews, service_providers, users, wishlist

## Admin pages

Overview, Verification queue, Providers, Listings, Bookings, Groups & activities, Cooks & rides, Experience requests, Rewards, Local impact, Disputes, Problem reports, Reviews, Places & sources, Planner evaluation, App feedback, Notifications, Policy settings, Audit log, Admins & roles, and the detail pages of a sign-up, a provider and a booking.

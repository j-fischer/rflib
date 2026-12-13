public without sharing class rflib_PublicGroupMemberManagerController {

    private static rflib_Logger LOGGER = rflib_LoggerUtil.getFactory().createLogger('rflib_PublicGroupMemberManagerController');

    @AuraEnabled(cacheable=true)
    public static Boolean canUserModifyGroupMemberships() {
        try {
            rflib_LoggerUtil.logInternal(LOGGER, 'canUserModifyGroupMemberships() invoked');
            Map<String, Schema.SObjectType> schemaMap = Schema.getGlobalDescribe();
            Schema.SObjectType groupMemberType = schemaMap.get('GroupMember');
            Boolean isCreateable = groupMemberType.getDescribe().isCreateable();
            
            rflib_LoggerUtil.logInternal(LOGGER, 'GroupMember is isCreateable: {0}', new List<Object>{ isCreateable });
            return isCreateable;
        } catch (Exception ex) {
            LOGGER.error('Error in canUserModifyGroupMemberships: {0}', new List<Object>{ ex.getMessage() });
            throw rflib_ControllerUtil.createAuraHandledException('An error occurred while checking user permissions: ' + ex.getMessage());
        }
    }

    @AuraEnabled
    public static List<User> getGroupMembers(String groupApiName) {
        rflib_LoggerUtil.logInternal(LOGGER, 'Fetching group members for group: ' + groupApiName);
        try {
            Group targetGroup = [SELECT Id FROM Group WHERE DeveloperName = :groupApiName AND Type = 'Regular' WITH SYSTEM_MODE LIMIT 1];

            List<User> users = [
                SELECT Id, Name, Username, Email
                FROM User
                WHERE Id IN (
                    SELECT UserOrGroupId
                    FROM GroupMember
                    WHERE GroupId = :targetGroup.Id
                )
                WITH SYSTEM_MODE
            ];
            
            rflib_LoggerUtil.logInternal(LOGGER, 'Group members fetched successfully: ' + JSON.serialize(users));
            return users;
        } catch (Exception ex) {
            LOGGER.error('Error fetching group members: ' + ex.getMessage(), ex);
            throw rflib_ControllerUtil.createAuraHandledException('Error fetching group members: ' + ex.getMessage());
        }
    }

    @AuraEnabled
    public static void addUserToGroup(String groupApiName, Id userId) {
        rflib_LoggerUtil.logInternal(LOGGER, 'Adding user ' + userId + ' to group: ' + groupApiName);
        try {
            if (!Schema.SObjectType.GroupMember.isCreateable()) {
                throw rflib_ControllerUtil.createAuraHandledException('You do not have permission to add group members.');
            }

            Group targetGroup = [SELECT Id FROM Group WHERE DeveloperName = :groupApiName AND Type = 'Regular' WITH SYSTEM_MODE LIMIT 1];
            Integer existingMembers = [
                SELECT COUNT() 
                FROM GroupMember 
                WHERE GroupId = :targetGroup.Id AND UserOrGroupId = :userId
                WITH SYSTEM_MODE
            ];
            if (existingMembers == 0) {
                GroupMember gm = new GroupMember(GroupId = targetGroup.Id, UserOrGroupId = userId);
                Database.insert(gm, AccessLevel.USER_MODE);
                rflib_LoggerUtil.logInternal(LOGGER, 'User ' + userId + ' added to group successfully.');
            } else {
                LOGGER.warn('User ' + userId + ' is already a member of the group.');
                throw rflib_ControllerUtil.createAuraHandledException('User is already a member of the group.');
            }
        } catch (Exception ex) {
            LOGGER.error('Error adding user to group: ' + ex.getMessage(), ex);
            throw rflib_ControllerUtil.createAuraHandledException('Error adding user to group: ' + ex.getMessage());
        }
    }

    @AuraEnabled
    public static void removeUserFromGroup(String groupApiName, Id userId) {
        rflib_LoggerUtil.logInternal(LOGGER, 'Removing user ' + userId + ' from group: ' + groupApiName);
        try {
            if (!Schema.SObjectType.GroupMember.isDeletable()) {
                throw rflib_ControllerUtil.createAuraHandledException('You do not have permission to remove group members.');
            }

            Group targetGroup = [SELECT Id FROM Group WHERE DeveloperName = :groupApiName AND Type = 'Regular' WITH SYSTEM_MODE LIMIT 1];
            List<GroupMember> membersToDelete = [
                SELECT Id 
                FROM GroupMember 
                WHERE GroupId = :targetGroup.Id AND UserOrGroupId = :userId
                WITH SYSTEM_MODE
            ];
            if (!membersToDelete.isEmpty()) {
                Database.delete(membersToDelete, AccessLevel.USER_MODE);
                rflib_LoggerUtil.logInternal(LOGGER, 'User ' + userId + ' removed from group successfully.');
            } else {
                LOGGER.warn('User ' + userId + ' is not a member of the group.');
                throw rflib_ControllerUtil.createAuraHandledException('User is not a member of the group.');
            }
        } catch (Exception ex) {
            LOGGER.error('Error removing user from group: ' + ex.getMessage(), ex);
            throw rflib_ControllerUtil.createAuraHandledException('Error removing user from group: ' + ex.getMessage());
        }
    }
}
